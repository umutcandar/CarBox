#!/usr/bin/env python3
"""App Store Connect API yardımcıları (CarBox TestFlight iş akışı için).

Gizli değerler yalnızca ortam değişkenlerinden okunur ve hiçbir zaman yazdırılmaz:
  ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH (.p8 dosyasının yolu)

Komutlar:
  preflight <bundle_id> <app_name>   Bundle ID'yi kaydeder (yoksa), uygulama kaydını kontrol eder.
  testers <bundle_id> <build_number> [e-posta ...]
                                      Derlemenin işlenmesini bekler, dahili test grubunu hazırlar,
                                      verilen e-postaları dahili test kullanıcısı olarak ekler.
"""
import json, os, sys, time, urllib.error, urllib.request

import jwt  # PyJWT

API = "https://api.appstoreconnect.apple.com/v1"
GROUP_NAME = "Candar Dahili"


def token():
    with open(os.environ["ASC_KEY_PATH"]) as f:
        key = f.read()
    now = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 1100, "aud": "appstoreconnect-v1"},
        key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})


def call(method, path, body=None):
    url = path if path.startswith("http") else API + path
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method, headers={
        "Authorization": "Bearer " + token(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read()
            return r.status, (json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        raw = e.read()
        try:
            return e.code, json.loads(raw)
        except Exception:
            return e.code, {"raw": raw.decode(errors="replace")}


def errors(resp):
    return "; ".join(f"{e.get('title')}: {e.get('detail')}" for e in resp.get("errors", [])) or str(resp)[:500]


def find_app(bundle_id):
    st, r = call("GET", f"/apps?filter[bundleId]={bundle_id}&limit=1")
    if st != 200:
        sys.exit(f"Uygulama listesi okunamadı ({st}): {errors(r)}")
    return r["data"][0] if r["data"] else None


def preflight(bundle_id, app_name):
    st, r = call("GET", f"/bundleIds?filter[identifier]={bundle_id}&filter[platform]=IOS&limit=5")
    if st != 200:
        sys.exit(f"API anahtarı çalışmadı ({st}): {errors(r)}")
    if not [b for b in r["data"] if b["attributes"]["identifier"] == bundle_id]:
        st, r = call("POST", "/bundleIds", {"data": {"type": "bundleIds", "attributes": {
            "identifier": bundle_id, "name": app_name, "platform": "IOS"}}})
        print(f"Bundle ID kaydı: {bundle_id} -> {st}" + ("" if st == 201 else " " + errors(r)))
        if st != 201:
            sys.exit(1)
    else:
        print(f"Bundle ID zaten kayıtlı: {bundle_id}")
    app = find_app(bundle_id)
    if not app:
        print(f"::error::App Store Connect'te {bundle_id} için uygulama kaydı yok. "
              "App Store Connect > Uygulamalar > + > Yeni Uygulama (iOS, ad: CarBox, bundle ID: "
              f"{bundle_id}, SKU: carbox-ios) ile oluşturun; Apple API'si uygulama oluşturmaya izin vermiyor.")
        sys.exit(1)
    print(f"Uygulama kaydı bulundu: {app['attributes']['name']} (id {app['id']})")


def testers(bundle_id, build_number, emails):
    app = find_app(bundle_id)
    if not app:
        sys.exit("Uygulama kaydı yok.")
    app_id = app["id"]
    build = None
    for _ in range(60):  # en fazla ~30 dk
        st, r = call("GET", f"/builds?filter[app]={app_id}&filter[version]={build_number}&limit=1")
        if st == 200 and r["data"]:
            build = r["data"][0]
            state = build["attributes"]["processingState"]
            print(f"Derleme {build_number}: {state}")
            if state != "PROCESSING":
                break
        else:
            print(f"Derleme {build_number} henüz görünmüyor…")
        time.sleep(30)
    if not build:
        sys.exit("Derleme App Store Connect'te görünmedi.")
    if build["attributes"]["processingState"] != "VALID":
        sys.exit(f"Derleme işlenemedi: {build['attributes']['processingState']}")

    st, r = call("GET", f"/apps/{app_id}/betaGroups?limit=50")
    group = next((g for g in r.get("data", []) if g["attributes"].get("isInternalGroup")
                  and g["attributes"]["name"] == GROUP_NAME), None)
    if not group:
        st, r = call("POST", "/betaGroups", {"data": {"type": "betaGroups", "attributes": {
            "name": GROUP_NAME, "isInternalGroup": True, "hasAccessToAllBuilds": True},
            "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})
        if st != 201:
            sys.exit(f"Dahili grup oluşturulamadı ({st}): {errors(r)}")
        group = r["data"]
        print(f"Dahili test grubu oluşturuldu: {GROUP_NAME}")
    else:
        print(f"Dahili test grubu mevcut: {GROUP_NAME}")
    gid = group["id"]
    if not group["attributes"].get("hasAccessToAllBuilds"):
        st, r = call("POST", f"/betaGroups/{gid}/relationships/builds",
                     {"data": [{"type": "builds", "id": build["id"]}]})
        print(f"Derleme gruba eklendi -> {st}")
    for email in [e for e in emails if e]:
        st, r = call("POST", "/betaTesters", {"data": {"type": "betaTesters", "attributes": {"email": email},
                     "relationships": {"betaGroups": {"data": [{"type": "betaGroups", "id": gid}]}}}})
        # Dahili test kullanıcısı App Store Connect kullanıcısı olmalıdır.
        masked = email[:2] + "***@" + email.split("@")[-1]
        print(f"Test kullanıcısı {masked} -> {st}" + ("" if st in (200, 201) else " " + errors(r)))
    print("Tamam: derleme TestFlight'ta işlendi.")


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "preflight":
        preflight(sys.argv[2], sys.argv[3])
    elif cmd == "testers":
        testers(sys.argv[2], sys.argv[3], sys.argv[4:])
    else:
        sys.exit("bilinmeyen komut")
