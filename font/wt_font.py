"""Windows Terminal settings.json 의 글꼴(font.face)을 바꾼다. font/install.sh 가 WSL 에서 부른다.

사용: python3 wt_font.py SETTINGS FACE OUT
종료 코드: 0 = 바꿀 것이 있어 OUT 에 새 내용을 썼다 (SETTINGS 는 그대로, 덮어쓰기는 호출부가 백업 후에)
           1 = 이미 그 값이다
           2 = 읽을 수 없다 (주석이 든 JSONC, 예전 형식 등) - 손대지 않는다

profiles.defaults 만 바꾼다.
- WSL 이 Fragments 로 넣는 프로필에는 글꼴("Ubuntu Sans Mono")이 들어 있지만, profiles.defaults 가
  그보다 우선한다. WT 의 SettingsLoader::FinalizeLayering 이 profiles.defaults 를 각 프로필의 가장
  중요한 부모(AddMostImportantParent)로, 프래그먼트 프로필은 가장 덜 중요한 부모로 붙인다
  (microsoft/terminal CascadiaSettingsSerialization.cpp, IInheritable.h 에서 확인).
- 프로필 항목에 직접 넣지 않는다. 그러면 나중에 기본값 글꼴을 바꿔도 그 프로필만 안 바뀐다.
  settings.json 의 프로필에 사용자가 따로 지정한 글꼴은 기본값보다 우선하므로, 알리기만 한다.
"""
import json
import sys


def main():
    path, face, out = sys.argv[1:4]
    with open(path, "rb") as fh:
        raw = fh.read()
    bom = raw.startswith(b"\xef\xbb\xbf")
    text = raw.decode("utf-8-sig")
    try:
        settings = json.loads(text)
    except ValueError as err:
        print("   JSON 으로 읽지 못했습니다 (주석이 있으면 이렇게 된다): %s" % err, file=sys.stderr)
        return 2
    profiles = settings.get("profiles")
    if not isinstance(profiles, dict):
        print("   profiles 가 예전 형식(배열)입니다.", file=sys.stderr)
        return 2

    for profile in profiles.get("list", []):
        if not isinstance(profile, dict):
            continue
        own = (profile.get("font") or {}).get("face") or profile.get("fontFace")
        if own and own != face:
            print("   ⚠️  프로필 '%s' 에는 글꼴 '%s' 가 따로 지정돼 있어 기본값이 적용되지 않습니다."
                  % (profile.get("name", "?"), own), file=sys.stderr)

    defaults = profiles.get("defaults")
    if not isinstance(defaults, dict):
        defaults = {}
        profiles["defaults"] = defaults
    font = defaults.get("font")
    if not isinstance(font, dict):
        font = {}
    # fontFace 는 font.face 이전의 키. 남아 있으면 어느 쪽이 쓰일지 헷갈리므로 지운다.
    if font.get("face") == face and "fontFace" not in defaults:
        return 1
    font["face"] = face
    defaults["font"] = font
    defaults.pop("fontFace", None)

    new = json.dumps(settings, ensure_ascii=False, indent=4) + "\n"
    if "\r\n" in text:
        new = new.replace("\n", "\r\n")
    with open(out, "wb") as fh:
        fh.write((b"\xef\xbb\xbf" if bom else b"") + new.encode("utf-8"))
    print("   profiles.defaults.font.face = \"%s\"" % face)
    return 0


sys.exit(main())
