#!/usr/bin/env python3
"""Steam Guard mobile authenticator helpers (standard library only).

  steamguard.py code                 print the current Steam Guard code for $STEAM_SHARED_SECRET
  steamguard.py watch <minutes>      print the code, and each new one, for that many minutes
  steamguard.py link <dir>           sign in and add a new mobile authenticator (does not activate it yet);
                                     writes <dir>/<account>.maFile and <dir>/state.json
  steamguard.py finalize <dir>       ask for the activation code Steam sent and activate the authenticator
  steamguard.py close <dir> [text]   close the GitHub issue used for the codes, if still open

`code` and `watch` read STEAM_SHARED_SECRET as SDA's base64 shared_secret, as an otpauth:// URI, or as
base32; or, when that is unset, the shared_secret of the .maFile at $STEAM_MAFILE.
It uses Steam's clock and waits for a fresh 30-second window when fewer than
$STEAM_TOTP_MIN_SECONDS_LEFT (default 10) seconds are left, so the code does not expire mid-login.

link/finalize read STEAM_USERNAME and STEAM_PASSWORD. Any code Steam asks for (the email sign-in code,
the activation code) is asked for in a GitHub issue: $GITHUB_TOKEN (issues: write), $GITHUB_REPOSITORY
and $STEAM_SETUP_ACTOR (only that GitHub user's replies are read; each reply is deleted once read).
The .maFile has the same format as Steam Desktop Authenticator's (unencrypted).
"""
import base64, hashlib, hmac, json, os, re, struct, sys, time, uuid
import urllib.error, urllib.parse, urllib.request

STEAM_CHARS = "23456789BCDFGHJKMNPQRTVWXY"
STEAM_API = "https://api.steampowered.com"
DEVICE_NAME = "RMH TTT GitHub Actions"

# EAuthSessionGuardType
GUARD_NONE, GUARD_EMAIL_CODE, GUARD_DEVICE_CODE, GUARD_DEVICE_CONFIRM, GUARD_EMAIL_CONFIRM = 1, 2, 3, 4, 5
GUARD_NAMES = {"k_EAuthSessionGuardType_None": 1, "k_EAuthSessionGuardType_EmailCode": 2,
               "k_EAuthSessionGuardType_DeviceCode": 3, "k_EAuthSessionGuardType_DeviceConfirmation": 4,
               "k_EAuthSessionGuardType_EmailConfirmation": 5, "k_EAuthSessionGuardType_MachineToken": 6}
ERESULT = {2: "generic failure", 5: "wrong password", 8: "invalid parameter", 9: "sign-in session expired",
           15: "access denied", 29: "already done", 63: "account login denied", 65: "wrong code",
           84: "rate limited: too many attempts, wait an hour or so", 87: "account login denied: too many attempts",
           88: "wrong Steam Guard code"}


class Fail(Exception):
    pass


def log(msg):
    print("[%s] %s" % (time.strftime("%H:%M:%S"), msg), file=sys.stderr, flush=True)


# Values never written to the log (shown as <redacted N chars>); in GitHub Actions they are also masked.
SECRET_KEYS = {"shared_secret", "identity_secret", "secret_1", "revocation_code", "uri", "access_token",
               "refresh_token", "encrypted_password", "code", "activation_code", "authenticator_code",
               "weak_token", "new_guard_data", "guard_data", "token_gid", "replacement_token", "body"}


def mask(value):
    """Ask GitHub Actions to hide value in all later log output."""
    if value and os.environ.get("GITHUB_ACTIONS") and len(str(value)) >= 4:
        print("::add-mask::%s" % value, flush=True)


def redact(obj):
    if isinstance(obj, dict):
        return {k: ("<redacted %d chars>" % len(json.dumps(v)) if k in SECRET_KEYS and v not in (None, "")
                    else redact(v)) for k, v in obj.items()}
    if isinstance(obj, list):
        return [redact(v) for v in obj]
    return obj


def show(obj, limit=600):
    text = json.dumps(redact(obj), separators=(",", ":"))
    return text if len(text) <= limit else text[:limit] + "...(%d chars)" % len(text)


# ---------------------------------------------------------------- codes

def steam_totp(shared_secret, t=None):
    """Steam Guard mobile code (the 5-character code the Steam app shows). shared_secret: raw bytes or base64."""
    key = shared_secret if isinstance(shared_secret, bytes) else base64.b64decode(shared_secret)
    counter = int((time.time() if t is None else t) // 30)
    mac = hmac.new(key, struct.pack(">Q", counter), hashlib.sha1).digest()
    off = mac[19] & 0x0F
    full = struct.unpack(">I", mac[off:off + 4])[0] & 0x7FFFFFFF
    code = ""
    for _ in range(5):
        code += STEAM_CHARS[full % len(STEAM_CHARS)]
        full //= len(STEAM_CHARS)
    return code


def parse_secret(text):
    """shared_secret bytes from SDA's base64, an otpauth:// URI (the data in an authenticator QR), or base32."""
    s = text.strip()
    if s.lower().startswith("otpauth"):
        q = urllib.parse.parse_qs(urllib.parse.urlparse(s).query)
        if not q.get("secret"):
            raise Fail("the otpauth URI has no secret= part")
        return b32decode(q["secret"][0])
    if len(s) in (28, 44) and re.fullmatch(r"[A-Za-z0-9+/]+=*", s):  # base64 of 20 / 32 bytes
        return base64.b64decode(s)
    if re.fullmatch(r"[A-Za-z2-7 ]+=*", s):
        return b32decode(s)
    try:
        return base64.b64decode(s, validate=True)
    except ValueError:
        raise Fail("STEAM_SHARED_SECRET is not base64, base32 or an otpauth:// URI")


def b32decode(s):
    s = s.replace(" ", "").upper().rstrip("=")
    return base64.b32decode(s + "=" * (-len(s) % 8))


def steam_time_offset():
    """Seconds to add to the local clock to get Steam's (0 if Steam can't be reached)."""
    try:
        r = urllib.request.urlopen(urllib.request.Request(
            STEAM_API + "/ITwoFactorService/QueryTime/v1/", data=b""), timeout=10)
        server = int(json.load(r)["response"]["server_time"])
        return server - time.time()
    except Exception as e:  # noqa: BLE001 - any failure: fall back to the local clock
        log("warning: could not read Steam's clock (%s); using this machine's clock" % e)
        return 0.0


def load_key():
    secret = os.environ.get("STEAM_SHARED_SECRET", "").strip()
    if secret:
        return parse_secret(secret)
    path = os.environ.get("STEAM_MAFILE", "").strip()
    if not path:
        raise Fail("STEAM_SHARED_SECRET is not set")
    try:
        data = json.load(open(path, encoding="utf-8-sig"))
    except ValueError:
        raise Fail("%s is not a readable .maFile (if Steam Desktop Authenticator encrypted it, turn its "
                   "encryption off and export it again)" % os.path.basename(path))
    if not data.get("shared_secret"):
        raise Fail("%s has no shared_secret" % os.path.basename(path))
    return parse_secret(data["shared_secret"])


def cmd_code():
    key = load_key()
    min_left = float(os.environ.get("STEAM_TOTP_MIN_SECONDS_LEFT", "10"))
    offset = steam_time_offset()
    left = 30 - (time.time() + offset) % 30
    if left < min_left:
        log("Steam Guard code changes in %.0fs: waiting for the next one" % left)
        time.sleep(left + 1)
    print(steam_totp(key, time.time() + offset))


def cmd_watch(minutes):
    """Print the current code and each new one for `minutes` minutes (for reading off a live log)."""
    key = load_key()
    offset = steam_time_offset()
    log("Steam's clock is %+.1fs from this machine's" % offset)
    end = time.time() + minutes * 60
    while True:
        now = time.time() + offset
        start = int(now // 30) * 30
        print("Steam Guard code: %s   (%s-%s UTC, %2.0fs left)" % (
            steam_totp(key, now), time.strftime("%H:%M:%S", time.gmtime(start)),
            time.strftime("%H:%M:%S", time.gmtime(start + 30)), start + 30 - now), flush=True)
        time.sleep(start + 30 - now + 0.5)
        if time.time() >= end:
            break
    print("Stopped after %g minutes. Codes shown above have expired: run the workflow again for a new one."
          % minutes, flush=True)


# ---------------------------------------------------------------- Steam Web API

def steam_api(iface, method, args, token=None, get=False):
    """Call a Steam service method with input_json. Returns (eresult, response dict)."""
    url = "%s/%s/%s/v1/" % (STEAM_API, iface, method)
    query = {"access_token": token} if token else {}
    body = {"input_json": json.dumps(args)}
    data = None
    if get:
        query.update(body)
    else:
        data = urllib.parse.urlencode(body).encode()
    if query:
        url += "?" + urllib.parse.urlencode(query)
    log("[steam] %s %s.%s %s%s" % ("GET" if get else "POST", iface, method, show(args),
                                    " (with access token)" if token else ""))
    for attempt in range(4):
        start = time.time()
        try:
            req = urllib.request.Request(url, data=data, headers={"Accept": "application/json"})
            with urllib.request.urlopen(req, timeout=30) as r:
                eresult = int(r.headers.get("x-eresult") or 1)
                errmsg = r.headers.get("x-error_message") or ""
                http = r.status
                text = r.read().decode("utf-8", "replace")
            break
        except urllib.error.HTTPError as e:
            detail = "HTTP %d, EResult %s %s, body %r" % (e.code, e.headers.get("x-eresult"),
                                                          e.headers.get("x-error_message") or "", e.read()[:300])
            log("[steam]   -> %s (%.1fs)" % (detail, time.time() - start))
            if e.code in (401, 403):
                raise Fail("Steam refused %s (%s): sign-in token not accepted" % (method, detail))
            if e.code < 500 or attempt == 3:
                raise Fail("Steam %s failed: %s" % (method, detail))
        except (urllib.error.URLError, OSError) as e:
            log("[steam]   -> network error: %s (%.1fs)" % (e, time.time() - start))
            if attempt == 3:
                raise Fail("could not reach Steam (%s): %s" % (method, e))
        log("[steam]   retrying (attempt %d of 4)" % (attempt + 2))
        time.sleep(3 * (attempt + 1))
    try:
        resp = json.loads(text).get("response", {}) if text.strip() else {}
    except ValueError:
        log("[steam]   response is not JSON: %r" % text[:300])
        resp = {}
    for k in SECRET_KEYS:
        if isinstance(resp.get(k), str):
            mask(resp[k])
    log("[steam]   -> HTTP %d, EResult %d%s (%.1fs) %s" % (
        http, eresult, " " + eresult_text(eresult) if eresult != 1 else "",
        time.time() - start, show(resp)) + (" x-error_message=%r" % errmsg if errmsg else ""))
    return eresult, resp


def eresult_text(e):
    return "%s (EResult %d)" % (ERESULT.get(e, "error"), e)


def rsa_encrypt(message, mod_hex, exp_hex):
    """RSA PKCS#1 v1.5 encryption, base64 (what Steam's sign-in expects for the password)."""
    n, e = int(mod_hex, 16), int(exp_hex, 16)
    k = (n.bit_length() + 7) // 8
    m = message.encode("utf-8")
    if len(m) > k - 11:
        raise Fail("password too long")
    pad = b""
    while len(pad) < k - 3 - len(m):
        pad += bytes(b for b in os.urandom(k) if b)[:k - 3 - len(m) - len(pad)]
    c = pow(int.from_bytes(b"\x00\x02" + pad + b"\x00" + m, "big"), e, n)
    return base64.b64encode(c.to_bytes(k, "big")).decode()


# ---------------------------------------------------------------- GitHub issue: where codes are asked for

class Issue:
    def __init__(self, number=None):
        self.token = os.environ.get("GITHUB_TOKEN", "")
        self.repo = os.environ.get("GITHUB_REPOSITORY", "")
        self.actor = os.environ.get("STEAM_SETUP_ACTOR", "") or os.environ.get("GITHUB_ACTOR", "")
        self.api = os.environ.get("GITHUB_API_URL", "https://api.github.com")
        self.number = number
        if not (self.token and self.repo and self.actor):
            raise Fail("GITHUB_TOKEN, GITHUB_REPOSITORY and STEAM_SETUP_ACTOR must be set to ask for codes")

    def gh(self, method, path, body=None):
        req = urllib.request.Request(
            self.api + path, method=method, data=None if body is None else json.dumps(body).encode(),
            headers={"Authorization": "Bearer " + self.token, "Accept": "application/vnd.github+json",
                     "X-GitHub-Api-Version": "2022-11-28", "Content-Type": "application/json"})
        quiet = method == "GET" and path.split("?")[0].endswith("/comments")  # polled every 5 s
        for attempt in range(4):
            try:
                with urllib.request.urlopen(req, timeout=30) as r:
                    text = r.read().decode()
                    result = json.loads(text) if text.strip() else None
                    if not quiet:
                        log("[github] %s %s -> HTTP %d" % (method, path, r.status))
                    return result
            except urllib.error.HTTPError as e:
                body = e.read()[:300]
                log("[github] %s %s -> HTTP %d %r" % (method, path, e.code, body))
                if e.code < 500 or attempt == 3:
                    hint = (" (the workflow needs `permissions: issues: write`, and Issues must be enabled "
                            "in the repository settings)" if e.code in (403, 404, 410) else "")
                    raise Fail("GitHub %s %s failed: HTTP %d %s%s" % (method, path, e.code, body, hint))
            except (urllib.error.URLError, OSError) as e:
                log("[github] %s %s -> network error: %s" % (method, path, e))
                if attempt == 3:
                    raise Fail("could not reach GitHub: %s" % e)
            time.sleep(3 * (attempt + 1))

    def open(self):
        if self.number:
            return
        run = "%s/%s/actions/runs/%s" % (os.environ.get("GITHUB_SERVER_URL", "https://github.com"), self.repo,
                                         os.environ.get("GITHUB_RUN_ID", ""))
        body = ("The **Set up Steam authenticator** workflow ([run](%s)) posts here when Steam sends a code.\n\n"
                "Reply with **only the code**. Only @%s's replies are read, and each one is deleted as soon as "
                "it is read. Reply `cancel` to stop. The workflow closes this issue when it finishes."
                % (run, self.actor))
        issue = self.gh("POST", "/repos/%s/issues" % self.repo,
                        {"title": "Steam authenticator setup: waiting for codes", "body": body})
        self.number = issue["number"]
        log("Codes are asked for in issue #%d: %s" % (self.number, issue["html_url"]))
        summary("**Reply with the codes Steam sends in [issue #%d](%s).**" % (self.number, issue["html_url"]))

    def say(self, text):
        self.open()
        return self.gh("POST", "/repos/%s/issues/%d/comments" % (self.repo, self.number), {"body": text})

    def ask(self, text, timeout=900):
        """Post text, wait for the actor's reply; return it upper-cased (the reply is deleted)."""
        asked = self.say("@%s %s\n\nReply with only the code, or `cancel`. Waiting up to %d minutes."
                         % (self.actor, text, timeout // 60))
        log("Waiting for a reply in the issue: " + text.replace("\n", " "))
        start = time.time()
        end = start + timeout
        seen = set()
        last_note = start
        while time.time() < end:
            time.sleep(5)
            if time.time() - last_note >= 60:
                last_note = time.time()
                log("Still waiting for a reply (%d of %d minutes)" % ((time.time() - start) // 60, timeout // 60))
            comments = self.gh("GET", "/repos/%s/issues/%d/comments?per_page=100&since=%s"
                               % (self.repo, self.number, urllib.parse.quote(asked["created_at"])))
            for c in comments or []:
                if c["id"] <= asked["id"] or c["id"] in seen:
                    continue
                seen.add(c["id"])
                who = (c.get("user") or {}).get("login", "")
                if who.lower() != self.actor.lower():
                    log("Ignoring comment %d by %s (only %s's replies are read)" % (c["id"], who, self.actor))
                    continue
                reply = (c.get("body") or "").strip().strip("`").strip()
                mask(reply)
                log("Reply %d from %s: %d characters" % (c["id"], who, len(reply)))
                try:
                    self.gh("DELETE", "/repos/%s/issues/comments/%d" % (self.repo, c["id"]))
                except Fail as e:
                    log("warning: could not delete the reply: %s" % e)
                if reply.lower() == "cancel":
                    raise Fail("cancelled from the issue")
                if re.fullmatch(r"[A-Za-z0-9]{5,8}", reply):
                    self.say("Got it.")
                    return reply.upper()
                self.say("@%s That doesn't look like a code. Reply with only the code." % self.actor)
        raise Fail("no reply in the issue within %d minutes" % (timeout // 60))

    def close(self, text):
        if not self.number:
            return
        issue = self.gh("GET", "/repos/%s/issues/%d" % (self.repo, self.number))
        if issue.get("state") == "closed":
            return
        self.say(text)
        self.gh("PATCH", "/repos/%s/issues/%d" % (self.repo, self.number), {"state": "closed"})


def summary(text):
    path = os.environ.get("GITHUB_STEP_SUMMARY")
    if path:
        with open(path, "a", encoding="utf-8") as f:
            f.write(text + "\n\n")


# ---------------------------------------------------------------- sign in

def sign_in(user, password, issue):
    """Sign in like the Steam mobile app. Returns (steamid, access_token)."""
    e, key = steam_api("IAuthenticationService", "GetPasswordRSAPublicKey", {"account_name": user}, get=True)
    if e != 1 or not key.get("publickey_mod"):
        raise Fail("could not start signing in: " + eresult_text(e))
    e, r = steam_api("IAuthenticationService", "BeginAuthSessionViaCredentials", {
        "device_friendly_name": DEVICE_NAME,
        "account_name": user,
        "encrypted_password": rsa_encrypt(password, key["publickey_mod"], key["publickey_exp"]),
        "encryption_timestamp": str(key["timestamp"]),
        "remember_login": False,
        "platform_type": 3,  # k_EAuthTokenPlatformType_MobileApp
        "persistence": 1,
        "website_id": "Mobile",
        "device_details": {"device_friendly_name": DEVICE_NAME, "platform_type": 3,
                           "os_type": -500, "gaming_device_type": 528},
        "language": 0,
    })
    if e != 1 or not r.get("client_id"):
        raise Fail("Steam sign-in failed: %s%s" % (eresult_text(e),
                   ". Check STEAM_USERNAME (the login name) and STEAM_PASSWORD" if e == 5 else ""))
    session = {"client_id": r["client_id"], "request_id": r["request_id"]}
    steamid = r["steamid"]
    interval = max(float(r.get("interval") or 5), 2)
    guards = {}
    for c in r.get("allowed_confirmations", []):
        t = c.get("confirmation_type")
        t = GUARD_NAMES.get(t, t) if isinstance(t, str) and not t.isdigit() else int(t)
        guards[t] = c.get("associated_message", "")
    log("Steam sign-in started for steamid %s; Steam Guard options: %s (1 none, 2 email code, 3 app code, "
        "4 app approval, 5 email link)" % (steamid, sorted(guards)))

    def poll(timeout):
        log("Waiting for Steam to finish the sign-in (up to %d s, every %.0f s)" % (timeout, interval))
        end = time.time() + timeout
        while time.time() < end:
            e, p = steam_api("IAuthenticationService", "PollAuthSessionStatus", session)
            if e != 1:
                raise Fail("Steam sign-in failed while waiting: " + eresult_text(e))
            if p.get("new_client_id"):
                session["client_id"] = p["new_client_id"]
            if p.get("access_token"):
                return p["access_token"]
            if p.get("refresh_token"):
                e, g = steam_api("IAuthenticationService", "GenerateAccessTokenForApp",
                                 {"refresh_token": p["refresh_token"], "steamid": steamid})
                if g.get("access_token"):
                    return g["access_token"]
                raise Fail("signed in, but Steam gave no access token: " + eresult_text(e))
            log("Sign-in not confirmed yet")
            time.sleep(interval)
        raise Fail("Steam sign-in was not confirmed in time")

    if GUARD_NONE in guards:
        return steamid, poll(60)
    if GUARD_DEVICE_CODE in guards or GUARD_DEVICE_CONFIRM in guards:
        raise Fail("this account already has a mobile authenticator. Remove it first (Steam app -> Steam Guard -> "
                   "Remove Authenticator, or with its revocation code), then run this again")
    if GUARD_EMAIL_CODE in guards:
        where = guards[GUARD_EMAIL_CODE]
        for attempt in range(3):
            code = issue.ask("Steam emailed a **sign-in code**%s. What is it?"
                             % (" to your address at " + where if where else ""))
            e, _ = steam_api("IAuthenticationService", "UpdateAuthSessionWithSteamGuardCode",
                             {"client_id": session["client_id"], "steamid": steamid, "code": code,
                              "code_type": GUARD_EMAIL_CODE})
            if e == 1:
                return steamid, poll(60)
            if e not in (65, 88) or attempt == 2:
                raise Fail("Steam did not accept the email code: " + eresult_text(e))
            issue.say("Steam says that code is wrong.")
    if GUARD_EMAIL_CONFIRM in guards:
        issue.say("@%s Steam emailed you a sign-in link. Open it to allow the sign-in." % issue.actor)
        return steamid, poll(900)
    raise Fail("Steam asked for a sign-in check this tool can't answer (types %s)" % sorted(guards))


# ---------------------------------------------------------------- link / finalize

def cmd_link(outdir):
    user = os.environ.get("STEAM_USERNAME", "").strip()
    password = os.environ.get("STEAM_PASSWORD", "")
    if not user or not password:
        raise Fail("STEAM_USERNAME and STEAM_PASSWORD must be set")
    os.makedirs(outdir, exist_ok=True)
    issue = Issue()
    log("Setting up a mobile authenticator; codes are asked from GitHub user %s in %s" % (issue.actor, issue.repo))
    state = {}
    try:
        steamid, token = sign_in(user, password, issue)
        log("Signed in as %s" % steamid)
        device_id = "android:" + str(uuid.uuid4())
        log("Adding the authenticator (device id %s)" % device_id)
        e, r = steam_api("ITwoFactorService", "AddAuthenticator", {
            "steamid": steamid, "authenticator_type": 1, "device_identifier": device_id,
            "sms_phone_id": "1", "version": 2}, token=token)
        status = int(r.get("status") or 0)
        if status == 29 or e == 29:
            raise Fail("this account already has a mobile authenticator. Remove it first, then run this again")
        if status == 84 or e == 84:
            raise Fail("Steam is rate limiting authenticator changes on this account; try again later")
        if status != 1 or not r.get("shared_secret"):
            raise Fail("Steam did not add the authenticator (status %s, %s)%s" % (
                status or "-", eresult_text(e),
                ". The account may need a verified email address or phone number first" if status == 2 else ""))
        mafile = {
            "shared_secret": r["shared_secret"],
            "serial_number": str(r.get("serial_number", "")),
            "revocation_code": r.get("revocation_code", ""),
            "uri": r.get("uri", ""),
            "server_time": int(r.get("server_time") or 0),
            "account_name": r.get("account_name") or user,
            "token_gid": r.get("token_gid", ""),
            "identity_secret": r.get("identity_secret", ""),
            "secret_1": r.get("secret_1", ""),
            "status": status,
            "device_id": device_id,
            "phone_number_hint": r.get("phone_number_hint", ""),
            "fully_enrolled": True,
            "Session": {"SteamID": int(steamid)},
        }
        name = re.sub(r"[^A-Za-z0-9_.-]", "_", mafile["account_name"]) + ".maFile"
        with open(os.path.join(outdir, name), "w", encoding="utf-8") as f:
            json.dump(mafile, f, indent=2)
        state = {"mafile": name, "steamid": steamid, "access_token": token, "issue": issue.number,
                 "phone_hint": mafile["phone_number_hint"], "confirm_type": r.get("confirm_type")}
        log("Authenticator added (not active yet): serial %s, Steam will send the activation code %s "
            "(confirm_type %s); saved %s with fields %s" % (
                mafile["serial_number"], "by SMS to ..." + mafile["phone_number_hint"] if mafile["phone_number_hint"]
                else "by email", r.get("confirm_type"), name, ", ".join(sorted(k for k, v in mafile.items() if v))))
    except Fail:
        if issue.number:
            state["issue"] = issue.number
        raise
    finally:
        with open(os.path.join(outdir, "state.json"), "w", encoding="utf-8") as f:
            json.dump(state, f)


def cmd_finalize(outdir):
    state = json.load(open(os.path.join(outdir, "state.json"), encoding="utf-8"))
    mafile = json.load(open(os.path.join(outdir, state["mafile"]), encoding="utf-8"))
    issue = Issue(state.get("issue"))
    key = base64.b64decode(mafile["shared_secret"])
    where = ("by text message to the phone ending in %s" % state["phone_hint"]) if state.get("phone_hint") \
        else "by email"
    for attempt in range(3):
        code = issue.ask("Steam sent an **activation code** %s (subject like \"Steam Guard mobile authenticator\"). "
                         "What is it?" % where)
        t = int(time.time() + steam_time_offset())
        log("Activating with the code from the issue (attempt %d of 3), Steam time %d" % (attempt + 1, t))
        for step in range(30):
            e, r = steam_api("ITwoFactorService", "FinalizeAddAuthenticator", {
                "steamid": state["steamid"], "authenticator_code": steam_totp(key, t),
                "authenticator_time": str(t), "activation_code": code, "validate_sms_code": True},
                token=state["access_token"])
            status = int(r.get("status") or 0)
            log("Activation step %d: success=%s want_more=%s status=%s" % (
                step + 1, r.get("success"), r.get("want_more"), status or "-"))
            if r.get("want_more"):
                t += 30
                continue
            if r.get("success"):
                log("Authenticator activated")
                return
            if status == 89:
                break  # wrong activation code: ask again
            if status == 88 and step < 3:
                t = int(time.time() + steam_time_offset())
                continue
            raise Fail("Steam did not activate the authenticator (status %s, %s)" % (status or "-", eresult_text(e)))
        else:
            raise Fail("Steam kept asking for more codes; the authenticator was not activated")
        if attempt < 2:
            issue.say("Steam says that activation code is wrong.")
    raise Fail("wrong activation code three times; the authenticator was not activated")


def cmd_close(outdir, text):
    try:
        state = json.load(open(os.path.join(outdir, "state.json"), encoding="utf-8"))
    except (OSError, ValueError):
        return
    if state.get("issue"):
        Issue(state["issue"]).close(text)


def main(argv):
    cmd = argv[1] if len(argv) > 1 else ""
    try:
        if cmd == "code" and len(argv) == 2:
            cmd_code()
        elif cmd == "watch" and len(argv) == 3:
            try:
                minutes = float(argv[2])
            except ValueError:
                raise Fail("minutes must be a number")
            cmd_watch(min(max(minutes, 0.5), 30))
        elif cmd == "link" and len(argv) == 3:
            cmd_link(argv[2])
        elif cmd == "finalize" and len(argv) == 3:
            cmd_finalize(argv[2])
        elif cmd == "close" and len(argv) in (3, 4):
            cmd_close(argv[2], argv[3] if len(argv) == 4 else "Done.")
        else:
            sys.exit(__doc__)
    except Fail as e:
        if os.environ.get("GITHUB_ACTIONS"):
            print("::error::%s" % e, flush=True)
        sys.exit("error: %s" % e)


if __name__ == "__main__":
    main(sys.argv)
