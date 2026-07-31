#!/bin/bash
set -e

# Navigate to repo directory
REPO_DIR="$HOME/Documents/trading-journal"
if [ ! -d "$REPO_DIR" ]; then
    echo "❌ Repository not found: $REPO_DIR"
    exit 1
fi
cd "$REPO_DIR"

# Prompt user for month and year
read -p "Enter month and year (example: July 2026): " MONTH_YEAR

# Parse month and year into YYYY-MM format
PARSED=$(date -d "01 $MONTH_YEAR" +%Y-%m 2>/dev/null || \
         date -j -f "%B %Y" "01 $MONTH_YEAR" +%Y-%m 2>/dev/null)

if [ -z "$PARSED" ]; then
    echo "❌ Parsing error. Use format: July 2026"
    exit 1
fi

MONTH=$PARSED

# Calculate last day of the month
LAST_DAY=$(date -d "${MONTH}-01 + 1 month - 1 day" +%d 2>/dev/null || \
           date -j -v+1m -v-1d -f "%Y-%m-01" "${MONTH}-01" +%d 2>/dev/null)

EXPORT_DATE="${MONTH}-${LAST_DAY}"

# --- Умный поиск ВСЕХ файлов за указанный месяц ---
FILES_CSV=$(find data -maxdepth 1 -type f -name "*${MONTH}*")
FILES_VIDEO=$(find videos -maxdepth 1 -type f \( -name "*${MONTH}*.mov" -o -name "*${MONTH}*.mp4" \) )

if [ -z "$FILES_CSV" ]; then
    echo "❌ No CSV files containing '${MONTH}' found in data/ folder"
    exit 1
fi

if [ -z "$FILES_VIDEO" ]; then
    echo "❌ No Video files (.mov/.mp4) containing '${MONTH}' found in videos/ folder"
    exit 1
fi

# Считаем сделки по первому найденному CSV для информационной справки
FIRST_CSV=$(echo "$FILES_CSV" | head -n 1)
TRADE_COUNT=$(tail -n +2 "$FIRST_CSV" | wc -l)

echo "✅ Ready to commit the following files:"
echo "----------------------------------------"
echo "📂 CSV Files found:"
echo "$FILES_CSV"
echo ""
echo "🎥 Video Files found:"
echo "$FILES_VIDEO"
echo "----------------------------------------"
echo "   Month: $MONTH"
echo "   Date: $EXPORT_DATE (last day of month)"
echo "   Trades (in first CSV): $TRADE_COUNT"
echo "----------------------------------------"

# Confirmation prompt
read -p "Continue and push all these files? (y/n): " CONFIRM
if [ "$CONFIRM" != "y" ]; then
    echo "❌ Cancelled"
    exit 1
fi

# Stage all found files using xargs
echo "$FILES_CSV" | xargs -d '\n' git add
echo "$FILES_VIDEO" | xargs -d '\n' git add

# Create commit with backdated timestamp (last day of month)
git commit -m "Monthly journal: ${MONTH} (All files)" --date="$EXPORT_DATE"

# Create annotated tag (with force overwrite to prevent fatal errors)
git tag -f -a "v${MONTH}" -m "Monthly release: ${MONTH} | Exported: ${EXPORT_DATE} | Trades: ${TRADE_COUNT}"

echo "✅ Commit and tag updated locally with date: $EXPORT_DATE"

# Push to remote (with force flag for tags to overwrite on GitHub)
git push origin main
git push origin --tags -f

echo "✅ Push complete. All files are on GitHub!"

