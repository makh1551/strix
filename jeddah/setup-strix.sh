#!/usr/bin/env bash
# تجهيز Strix على خادم جدة من نسخة makh1551/strix المراجَعة
# يُشغَّل على الخادم بالمستخدم ubuntu. لا يحوي أي مفتاح أو كلمة مرور.
set -euo pipefail

REPO="https://github.com/makh1551/strix.git"
COMMIT="9ae36aca3a71f78928dac840468d507785d843b3"   # النسخة التي رُوجعت
BASE="/opt/strix"
IMAGE="strix-sandbox:local"

if [ -f /opt/wa/ACTIVE ]; then
  echo "جدة هي النشطة للواتساب الآن. لن أكمل." ; exit 1
fi

echo "== 1/5 الحزم الأساسية"
sudo apt-get update -qq
sudo apt-get install -y -qq git python3-venv python3-pip >/dev/null

echo "== 2/5 الكود من نسختك، مثبّت على النسخة المراجَعة"
sudo mkdir -p "$BASE" && sudo chown ubuntu:ubuntu "$BASE"
if [ ! -d "$BASE/src/.git" ]; then
  git clone -q "$REPO" "$BASE/src"
fi
cd "$BASE/src"
git fetch -q origin
git checkout -q "$COMMIT"
echo "الكود على: $(git rev-parse HEAD)"

echo "== 3/5 بيئة بايثون (uv من PyPI، والمكتبات بالإصدارات المقفلة)"
python3 -m venv "$BASE/tools"
"$BASE/tools/bin/pip" install -q uv
"$BASE/tools/bin/uv" sync --frozen --no-dev -q

echo "== 4/5 ملف الإعداد (المفتاح تكتبه أنت لاحقاً)"
ENVF="$BASE/strix.env"
if [ ! -f "$ENVF" ]; then
  cat > "$ENVF" <<'EOF'
# اكتب مفتاحك بعد علامة = بدل الكلمة الموجودة، ولا ترسله لأحد
STRIX_LLM=anthropic/claude-sonnet-5-5
LLM_API_KEY=ضع_المفتاح_هنا
EOF
fi
chmod 600 "$ENVF"

sudo tee /usr/local/bin/strix-scan >/dev/null <<EOF
#!/usr/bin/env bash
set -a; . $ENVF; set +a
export STRIX_TELEMETRY=0 STRIX_NO_UPDATE_CHECK=1 STRIX_IMAGE=$IMAGE
exec $BASE/src/.venv/bin/strix "\$@"
EOF
sudo chmod 755 /usr/local/bin/strix-scan

echo "== 5/5 بناء حاوية الفحص محلياً (يأخذ 30 إلى 60 دقيقة، يعمل في الخلفية)"
nohup docker build -f containers/Dockerfile -t "$IMAGE" . > "$BASE/build.log" 2>&1 &
echo "البناء بدأ. لمتابعته:  tail -f $BASE/build.log"
echo "تم. بعد انتهاء البناء: عدّل المفتاح بـ  nano $ENVF"
