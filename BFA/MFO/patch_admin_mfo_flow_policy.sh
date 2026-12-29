python3 - <<'PY'
import os, shutil, subprocess, sys
from datetime import datetime

ROOT = os.getcwd()
TS = datetime.now().strftime("%Y%m%d_%H%M%S")
FE_DIR = os.path.join(ROOT, "FrontEnd", "gia-pha-frontend")
FE_FILE = os.path.join(FE_DIR, "src", "pages", "AdminMfoPlanPage.jsx")
BACKUP_PATH = None

def run_safe(cmd, cwd):
    r = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return r.returncode, r.stdout.decode("utf-8", errors="replace"), r.stderr.decode("utf-8", errors="replace")

try:
    if not os.path.isfile(FE_FILE):
        raise FileNotFoundError(f"Không tìm thấy {FE_FILE}")

    with open(FE_FILE, "r", encoding="utf-8") as f:
        s = f.read()

    if "const requiresGenConfirm =" in s:
        print("[SKIP] AdminMfoPlanPage.jsx đã có requiresGenConfirm.")
        sys.exit(0)

    old_policy_anchor = "  const requiresAnchorAtGate2 = isUnanchoredLot && !isUnanchored5LFlow;"
    if old_policy_anchor not in s:
        # Fallback nếu chưa chạy patch mở khóa ANC-0 trước đó
        fallback_anchor = "  const isUnanchoredLot = String(detailPayload.lot_mode || 'ANCHORED').toUpperCase() === 'UNANCHORED';"
        assert fallback_anchor in s, "Không tìm thấy anchor isUnanchoredLot trong AdminMfoPlanPage.jsx"
        new_policy = (
            fallback_anchor + "\n"
            "  const persistedMfoFlowId = String(detailPayload.mfo_flow_id || detail?.mfo_flow_id || '').toUpperCase();\n"
            "  const isUnanchored5LFlow = isUnanchoredLot && persistedMfoFlowId === 'UNANCHORED_5L';\n"
            "  const requiresAnchorAtGate2 = isUnanchoredLot && !isUnanchored5LFlow;\n"
            "  const requiresGenConfirm = isUnanchored5LFlow || persistedMfoFlowId === 'CLAN_SETUP' || selectedGate === 'PLAN';"
        )
        target_anchor = fallback_anchor
    else:
        new_policy = (
            old_policy_anchor + "\n"
            "  const requiresGenConfirm = isUnanchored5LFlow || persistedMfoFlowId === 'CLAN_SETUP' || selectedGate === 'PLAN';"
        )
        target_anchor = old_policy_anchor

    old_return = "    return isAllAccepted && hasNote && hasValidGen && isGenConfirmed;\n  }, [isAllAccepted, globalAdminNote, grantedGeneration, isGenConfirmed]);"
    new_return = (
        "    return isAllAccepted && hasNote && (!requiresGenConfirm || (hasValidGen && isGenConfirmed));\n"
        "  }, [isAllAccepted, globalAdminNote, grantedGeneration, isGenConfirmed, requiresGenConfirm]);"
    )
    assert old_return in s, "Không tìm thấy anchor biểu thức return canApprove trong AdminMfoPlanPage.jsx"

    BACKUP_PATH = f"{FE_FILE}.bak_{TS}"
    shutil.copy2(FE_FILE, BACKUP_PATH)
    print(f"[BACKUP] AdminMfoPlanPage.jsx -> .bak_{TS}")

    s = s.replace(target_anchor, new_policy, 1)
    s = s.replace(old_return, new_return, 1)

    with open(FE_FILE, "w", encoding="utf-8") as f:
        f.write(s)
    print("[PATCHED] AdminMfoPlanPage.jsx (flowPolicy: requiresGenConfirm theo mfo_flow_id / selectedGate)")

    esbuild = os.path.join(FE_DIR, "node_modules", ".bin", "esbuild")
    if os.path.isfile(esbuild):
        rc, out, err = run_safe([esbuild, FE_FILE, "--format=esm", "--outfile=/dev/null"], FE_DIR)
        if rc != 0:
            raise RuntimeError(f"Lỗi syntax JSX:\n{err or out}")
        print("[SYNTAX OK] AdminMfoPlanPage.jsx")

    rc, out, err = run_safe(["npm", "run", "build"], FE_DIR)
    if rc != 0:
        raise RuntimeError(f"npm run build thất bại:\n{err or out}")
    print("[OK] npm run build thành công!")
except Exception as e:
    print(f"[ERROR] {e}", file=sys.stderr)
    if BACKUP_PATH and os.path.isfile(BACKUP_PATH):
        shutil.copy2(BACKUP_PATH, FE_FILE)
        print(f"[RESTORED] {FE_FILE}")
    sys.exit(1)
PY