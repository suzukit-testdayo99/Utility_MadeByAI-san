#!/bin/bash

# =============================================================================
# 週次ディレクトリ自動生成スクリプト (macOS & Linux 対応)
#
# 機能:
#   指定されたテーマと週に基づき、以下のディレクトリ構造を生成します。
#   ./[テーマ]/[YYYY-Www]/
#     ├── [MMDD_曜日]/ (月曜日)
#     ├── [MMDD_曜日]/ (火曜日)
#     ...
#     └── [MMDD_曜日]/ (日曜日)
#
# 使用法:
#   1. スクリプトに実行権限を付与:
#      chmod +x mkwkdir.sh
#
#   2. 実行:
#      ./mkwkdir.sh [テーマ名] [日付]
#
#   例1 (日付を指定):
#      ./mkwkdir.sh プロジェクトA 2025-W45
#
#   例2 (日付を省略 -> 現在の週を使用):
#      ./mkwkdir.sh 週報
#
# =============================================================================

# スクリプトのロケールを日本語（UTF-8）に設定し、曜日を「月」「火」...で取得
# 環境に ja_JP.UTF-8 がない場合は、英語(Mon, Tue...)になる場合があります
export LC_TIME=ja_JP.UTF-8

# --- 1. 引数の解析 ---

# 使用法を表示する関数
usage() {
    echo "使用法: $0 テーマ [年-W週]"
    echo "  [テーマ] : 作成するプロジェクト名やトピック名。"
    echo "  [年-W週]: オプション。YYYY-Www の形式 (例: 2025-W45)。"
    echo "           省略した場合、現在の日付の週が自動で適用されます。"
    echo ""
    echo "実行例:"
    echo "  ./$0 プロジェクトA 2025-W45"
    echo "  ./$0 週報"
    exit 1
}

# 引数が0個、または3個以上の場合は使い方を表示
if [ $# -eq 0 ] || [ $# -gt 2 ]; then
    usage
fi

THEME="$1"
YEAR_CW=""

if [ $# -eq 1 ]; then
    # 引数が1個の場合 (テーマのみ)
    # 現在の年とISOカレンダーウィークを取得
    YEAR_CW=$(date "+%G-W%V")
    echo "日付の指定がないため、現在の週 ($YEAR_CW) を使用します。"
else
    # 引数が2個の場合 (テーマと日付)
    YEAR_CW="$2"
    # 日付の形式を正規表現でチェック (例: 2025-W45)
    if ! [[ "$YEAR_CW" =~ ^[0-9]{4}-W[0-9]{2}$ ]]; then
        echo "エラー: 日付の形式が正しくありません。"
        echo "要求される形式: 'YYYY-Www' (例: 2025-W45)"
        exit 1
    fi
fi

# --- 2. メインディレクトリの作成 ---

# 作成するベースディレクトリのパス
BASE_DIR="./${THEME}/${YEAR_CW}"

echo ""
echo "----------------------------------------"
echo "テーマ: $THEME"
echo "対象週: $YEAR_CW"
echo "----------------------------------------"
echo ""
echo "ベースディレクトリを作成します:"
echo "-> $BASE_DIR"

# -p オプションで親ディレクトリも同時に作成
mkdir -p "$BASE_DIR"

# ディレクトリ作成の成功チェック
if [ $? -ne 0 ]; then
    echo "エラー: ディレクトリの作成に失敗しました: $BASE_DIR"
    exit 1
fi

# --- 3. 日別フォルダの作成 (OS互換対応) ---

echo ""
echo "日別フォルダを作成します..."

# OSの種類を判定 (Darwin = macOS)
OS_TYPE=$(uname)

# 年と週番号を分離 (例: 2025-W45 -> YEAR=2025, WEEK=45)
YEAR=${YEAR_CW%-W*}
WEEK=${YEAR_CW#*-W}
# 0 (月曜) から 6 (日曜) までループ
for i in $(seq 0 6); do
    
    DIR_DATE=""
    DIR_DAY=""
    DAY_NUM=$((i + 1)) # 曜日番号 (1=月曜 ... 7=日曜)

    if [ "$OS_TYPE" == "Darwin" ]; then
        # --- macOS (BSD date) の場合 ---
        
        # まず、指定された週の月曜日(1)のYYYY-MM-DD形式の日付を取得
        # (BSD dateは -v オプションでの週指定が複雑なため、%G-W%V-%u 形式をパースする)
        ###BASE_DATE_STR=$(date -j -f "%G-W%V-%u" "${YEAR}-W${WEEK}-1" "+%Y-%m-%d")
		BASE_DATE_STR=$(date -j -f "%Y-W%V-%u" "${YEAR}-W${WEEK}-1" "+%Y-%m-%d")
        
        if [ $? -ne 0 ]; then
            echo "エラー: macOSで日付の解析に失敗しました。入力された週 ($YEAR_CW) が存在するか確認してください。"
            # 作成したベースディレクトリを削除
            rmdir "$BASE_DIR"
            exit 1
        fi
        
        # 月曜日の日付に $i 日加算して対象の日付を計算
        TARGET_DATE_STR=$(date -j -f "%Y-%m-%d" -v+${i}d "$BASE_DATE_STR" "+%Y-%m-%d")
        
        # 該当日付から MMDD と 曜日 を取得
        DIR_DATE=$(date -j -f "%Y-%m-%d" "$TARGET_DATE_STR" "+%m%d")
        DIR_DAY=$(date -j -f "%Y-%m-%d" "$TARGET_DATE_STR" "+%a")

    else
        # --- Linux (GNU date) の場合 ---
        
        # GNU date は "YYYY-Www-d" 形式を直接解釈できる (d=曜日 1=月曜)
        DATE_STR="${YEAR_CW}-${DAY_NUM}" # 例: 2025-W45-1

        # 該当日付から MMDD と 曜日 を取得
        DIR_DATE=$(date -d "$DATE_STR" "+%m%d")
        DIR_DAY=$(date -d "$DATE_STR" "+%a")
    fi
    
    # 最終的なディレクトリ名 (例: 1103_月)
    DIR_NAME="${DIR_DATE}_${DIR_DAY}"
    
    echo "  -> $BASE_DIR/$DIR_NAME"
    mkdir -p "$BASE_DIR/$DIR_NAME"

done

echo ""
echo "✅ 完了しました。"

