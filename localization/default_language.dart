// Embedded fallback used when lang.json is missing.
const defaultLanguageJson = r'''{
  "language": "en",
  "translations": {
    "(発生ステップ {0})": {
      "en": "(Occurrence step {0})",
      "ja": "(発生ステップ {0})"
    },
    "Back（元の画面へ戻る）": {
      "en": "Back (return to previous screen)",
      "ja": "Back（元の画面へ戻る）"
    },
    "Bridgeを再確認": {
      "en": "Recheck Bridge",
      "ja": "Bridgeを再確認"
    },
    "Bridgeフォルダー": {
      "en": "Bridge folder",
      "ja": "Bridgeフォルダー"
    },
    "Bridge未接続": {
      "en": "Bridge disconnected",
      "ja": "Bridge未接続"
    },
    "Camera Bridge セットアップエラー": {
      "en": "Camera Bridge setup error",
      "ja": "Camera Bridge セットアップエラー"
    },
    "Camera Bridgeに接続してください": {
      "en": "Connect to Camera Bridge",
      "ja": "Camera Bridgeに接続してください"
    },
    "Global Flagはコントローラー内部のフラグです。物理入力ポートは変化しません。": {
      "en": "Global Flags are internal controller flags. Physical input ports do not change.",
      "ja": "Global Flagはコントローラー内部のフラグです。物理入力ポートは変化しません。"
    },
    "Global Flagを取得できませんでした。通信ログを確認してください。": {
      "en": "Could not read the Global Flag. Check the communication log.",
      "ja": "Global Flagを取得できませんでした。通信ログを確認してください。"
    },
    "Global Flag変更を確認できませんでした。通信ログを確認してください。": {
      "en": "Could not verify the Global Flag change. Check the communication log.",
      "ja": "Global Flag変更を確認できませんでした。通信ログを確認してください。"
    },
    "Global Flag変更エラー: {0}": {
      "en": "Global Flag change error: {0}",
      "ja": "Global Flag変更エラー: {0}"
    },
    "Global Flag読取りエラー: {0}": {
      "en": "Global Flag read error: {0}",
      "ja": "Global Flag読取りエラー: {0}"
    },
    "I/Oポート読取りエラー: {0}": {
      "en": "I/O port read error: {0}",
      "ja": "I/Oポート読取りエラー: {0}"
    },
    "I/O状態の自動更新にはロボットとのTCP接続が必要です。": {
      "en": "TCP connection to the robot is required for automatic I/O updates.",
      "ja": "I/O状態の自動更新にはロボットとのTCP接続が必要です。"
    },
    "I/O状態を取得できませんでした。開始番号と通信ログを確認してください。": {
      "en": "Could not read I/O status. Check the starting number and communication log.",
      "ja": "I/O状態を取得できませんでした。開始番号と通信ログを確認してください。"
    },
    "IAI MSELのGlobal Flag番号を入力してください。": {
      "en": "Enter the IAI MSEL Global Flag number.",
      "ja": "IAI MSELのGlobal Flag番号を入力してください。"
    },
    "IAI Protocol B実行チャンネル設定も確認してください。": {
      "en": "Check the IAI Protocol B execution channel setting.",
      "ja": "IAI Protocol B実行チャンネル設定も確認してください。"
    },
    "IAI設定を読み込めませんでした。\n{0}": {
      "en": "Could not load IAI settings.\n{0}",
      "ja": "IAI設定を読み込めませんでした。\n{0}"
    },
    "Inカテゴリ先頭番号": {
      "en": "First In category number",
      "ja": "Inカテゴリ先頭番号"
    },
    "JSONのcontrollerIpにIAIコントローラーのIPアドレスを設定してください。": {
      "en": "Set the IAI controller IP address in controllerIp in the JSON file.",
      "ja": "JSONのcontrollerIpにIAIコントローラーのIPアドレスを設定してください。"
    },
    "MSEL-PCX4の位置データを1件ずつ読取り・更新します。": {
      "en": "Read and update MSEL-PCX4 position data one record at a time.",
      "ja": "MSEL-PCX4の位置データを1件ずつ読取り・更新します。"
    },
    "MSELのGlobal Flag番号は600〜899で入力してください。": {
      "en": "Enter an MSEL Global Flag number from 600 to 899.",
      "ja": "MSELのGlobal Flag番号は600〜899で入力してください。"
    },
    "OFFにする": {
      "en": "Turn OFF",
      "ja": "OFFにする"
    },
    "ONにする": {
      "en": "Turn ON",
      "ja": "ONにする"
    },
    "OUT 360〜370 の状態を自動読取りします。": {
      "en": "Automatically read the status of OUT 360–370.",
      "ja": "OUT 360〜370 の状態を自動読取りします。"
    },
    "OpenCV処理エラー: {0}": {
      "en": "OpenCV processing error: {0}",
      "ja": "OpenCV処理エラー: {0}"
    },
    "Outカテゴリ先頭番号": {
      "en": "First Out category number",
      "ja": "Outカテゴリ先頭番号"
    },
    "PRG No. {0} の実行指令を送信しました。詳細は通信ログを確認してください。": {
      "en": "Sent the execution command for PRG No. {0}. Check the communication log for details.",
      "ja": "PRG No. {0} の実行指令を送信しました。詳細は通信ログを確認してください。"
    },
    "PRG No. {0} の終了を確認しました": {
      "en": "PRG No. {0} has finished.",
      "ja": "PRG No. {0} の終了を確認しました"
    },
    "PRG No. {0} は未開始です": {
      "en": "PRG No. {0} has not started.",
      "ja": "PRG No. {0} は未開始です"
    },
    "PRG No. {0} を実行します。\n": {
      "en": "Run PRG No. {0}.\n",
      "ja": "PRG No. {0} を実行します。\n"
    },
    "PRG No. {0} 実行中": {
      "en": "PRG No. {0} running",
      "ja": "PRG No. {0} 実行中"
    },
    "PRG No. {0} 実行中（ステップ {1}）": {
      "en": "PRG No. {0} running (step {1})",
      "ja": "PRG No. {0} 実行中（ステップ {1}）"
    },
    "PRG No. {0} 開始待ち…": {
      "en": "Waiting for PRG No. {0} to start",
      "ja": "PRG No. {0} 開始待ち…"
    },
    "PRG No.は1〜255で入力してください": {
      "en": "Enter a PRG No. from 1 to 255.",
      "ja": "PRG No.は1〜255で入力してください"
    },
    "PRG No.実行": {
      "en": "Run PRG No.",
      "ja": "PRG No.実行"
    },
    "SELプログラムが使用中の番号を確認してください。": {
      "en": "Check which numbers are in use by SEL programs.",
      "ja": "SELプログラムが使用中の番号を確認してください。"
    },
    "TCP待受エラー: {0}": {
      "en": "TCP listen error: {0}",
      "ja": "TCP待受エラー: {0}"
    },
    "TCP待受開始": {
      "en": "Start TCP listener",
      "ja": "TCP待受開始"
    },
    "TCP待機中: {0}:{1}": {
      "en": "Waiting for TCP: {0}:{1}",
      "ja": "TCP待機中: {0}:{1}"
    },
    "TCP接続": {
      "en": "Connect via TCP",
      "ja": "TCP接続"
    },
    "TCP接続: {0}:{1}": {
      "en": "TCP connected: {0}:{1}",
      "ja": "TCP接続: {0}:{1}"
    },
    "TCP接続が切断されました": {
      "en": "TCP connection closed",
      "ja": "TCP接続が切断されました"
    },
    "TCP接続エラー: {0}": {
      "en": "TCP connection error: {0}",
      "ja": "TCP接続エラー: {0}"
    },
    "TCP接続中": {
      "en": "Connecting via TCP",
      "ja": "TCP接続中"
    },
    "TCP接続待ち": {
      "en": "Waiting for TCP connection",
      "ja": "TCP接続待ち"
    },
    "TCP接続開始: {0}:{1}": {
      "en": "Starting TCP connection: {0}:{1}",
      "ja": "TCP接続開始: {0}:{1}"
    },
    "TXTはUTF-8で保存します。ログは古い順に書き出します。": {
      "en": "TXT files use UTF-8. Logs are exported oldest first.",
      "ja": "TXTはUTF-8で保存します。ログは古い順に書き出します。"
    },
    "TXT書き出し": {
      "en": "Export TXT",
      "ja": "TXT書き出し"
    },
    "XYZ移動指令エラー: {0}": {
      "en": "XYZ move command error: {0}",
      "ja": "XYZ移動指令エラー: {0}"
    },
    "XYZ移動設定": {
      "en": "XYZ movement settings",
      "ja": "XYZ移動設定"
    },
    "X・Y・Zには有限の数値を入力してください。": {
      "en": "Enter finite numbers for X, Y and Z.",
      "ja": "X・Y・Zには有限の数値を入力してください。"
    },
    "X・Y・Zのうち、少なくとも1軸に移動量を入力してください。": {
      "en": "Enter a movement amount for at least one of X, Y and Z.",
      "ja": "X・Y・Zのうち、少なくとも1軸に移動量を入力してください。"
    },
    "X・Y・Z・Rは有効な数値で入力してください": {
      "en": "Enter valid numbers for X, Y, Z and R.",
      "ja": "X・Y・Z・Rは有効な数値で入力してください"
    },
    "X軸": {
      "en": "X axis",
      "ja": "X軸"
    },
    "Y軸": {
      "en": "Y axis",
      "ja": "Y軸"
    },
    "Z軸": {
      "en": "Z axis",
      "ja": "Z軸"
    },
    "exe、_internal、bridge_config.jsonが必要です。": {
      "en": "exe, _internal and bridge_config.json are required.",
      "ja": "exe、_internal、bridge_config.jsonが必要です。"
    },
    "{0} 秒": {
      "en": "{0} seconds",
      "ja": "{0} 秒"
    },
    "{0}件": {
      "en": "{0} items",
      "ja": "{0}件"
    },
    "「実行状態を確認」で再確認してください。": {
      "en": "Use Check execution status to verify again.",
      "ja": "「実行状態を確認」で再確認してください。"
    },
    "このOSではTXT保存できません。「ログをコピー」を使用してください。": {
      "en": "TXT saving is unavailable on this OS. Use Copy log.",
      "ja": "このOSではTXT保存できません。「ログをコピー」を使用してください。"
    },
    "このOSではファイル保存に対応していません。「ログをコピー」を使用してください。": {
      "en": "File saving is unsupported on this OS. Use Copy log.",
      "ja": "このOSではファイル保存に対応していません。「ログをコピー」を使用してください。"
    },
    "カメラ2": {
      "en": "Camera 2",
      "ja": "カメラ2"
    },
    "カメラ2の画像を待っています": {
      "en": "Waiting for Camera 2 images",
      "ja": "カメラ2の画像を待っています"
    },
    "カメラ2の画像受信が停止しています。": {
      "en": "Camera 2 image reception has stopped.",
      "ja": "カメラ2の画像受信が停止しています。"
    },
    "キャンセル": {
      "en": "Cancel",
      "ja": "キャンセル"
    },
    "コントローラーから応答を受信しました。動作状態は元画面のログで確認できます。": {
      "en": "The controller responded. Check the original screen log for operation status.",
      "ja": "コントローラーから応答を受信しました。動作状態は元画面のログで確認できます。"
    },
    "コントローラーから読取り": {
      "en": "Read from controller",
      "ja": "コントローラーから読取り"
    },
    "コントローラー未接続です。先にTCP接続してください。": {
      "en": "Controller disconnected. Connect via TCP first.",
      "ja": "コントローラー未接続です。先にTCP接続してください。"
    },
    "サーボ OFF": {
      "en": "Servo OFF",
      "ja": "サーボ OFF"
    },
    "サーボ ON": {
      "en": "Servo ON",
      "ja": "サーボ ON"
    },
    "パスをコピー": {
      "en": "Copy path",
      "ja": "パスをコピー"
    },
    "ビルド済みのMarsCameraBridgeフォルダーの中身をすべてコピーしてください。": {
      "en": "Copy all contents of the built MarsCameraBridge folder.",
      "ja": "ビルド済みのMarsCameraBridgeフォルダーの中身をすべてコピーしてください。"
    },
    "プログラムエラー: {0} ": {
      "en": "Program error: {0} ",
      "ja": "プログラムエラー: {0} "
    },
    "プログラム実行": {
      "en": "Run program",
      "ja": "プログラム実行"
    },
    "プログラム実行の確認": {
      "en": "Confirm program execution",
      "ja": "プログラム実行の確認"
    },
    "プログラム実行指令エラー: {0}": {
      "en": "Program execution command error: {0}",
      "ja": "プログラム実行指令エラー: {0}"
    },
    "プログラム状態読取りエラー: {0}": {
      "en": "Program status read error: {0}",
      "ja": "プログラム状態読取りエラー: {0}"
    },
    "プログラム終了": {
      "en": "Program finished",
      "ja": "プログラム終了"
    },
    "ポーリング間隔": {
      "en": "Polling interval",
      "ja": "ポーリング間隔"
    },
    "ログの保存に失敗しました: {0}": {
      "en": "Failed to save log: {0}",
      "ja": "ログの保存に失敗しました: {0}"
    },
    "ログはまだありません": {
      "en": "No logs yet",
      "ja": "ログはまだありません"
    },
    "ログをコピー": {
      "en": "Copy log",
      "ja": "ログをコピー"
    },
    "ログをテキストファイルに保存しました: {0}": {
      "en": "Saved log to text file: {0}",
      "ja": "ログをテキストファイルに保存しました: {0}"
    },
    "ログ消去": {
      "en": "Clear log",
      "ja": "ログ消去"
    },
    "ロボットが動作する可能性があります。周囲の安全を確認してください。": {
      "en": "The robot may move. Check that the surrounding area is safe.",
      "ja": "ロボットが動作する可能性があります。周囲の安全を確認してください。"
    },
    "ロボットに登録済みのプログラム番号": {
      "en": "Program number registered on the robot",
      "ja": "ロボットに登録済みのプログラム番号"
    },
    "ロボット制御": {
      "en": "Robot control",
      "ja": "ロボット制御"
    },
    "ワークを検出しました。次の画像で速度を計算します。": {
      "en": "Workpiece detected. Speed will be calculated from the next image.",
      "ja": "ワークを検出しました。次の画像で速度を計算します。"
    },
    "位置データ": {
      "en": "Position data",
      "ja": "位置データ"
    },
    "位置データ {0} を更新し、コントローラーから読み戻しました": {
      "en": "Updated position data {0} and read it back from the controller.",
      "ja": "位置データ {0} を更新し、コントローラーから読み戻しました"
    },
    "位置データ {0} を読み取りました": {
      "en": "Read position data {0}.",
      "ja": "位置データ {0} を読み取りました"
    },
    "位置データの書込みはロボットの後続動作に影響します。": {
      "en": "Writing position data affects subsequent robot movements.",
      "ja": "位置データの書込みはロボットの後続動作に影響します。"
    },
    "位置データを更新": {
      "en": "Update position data",
      "ja": "位置データを更新"
    },
    "位置データ更新に失敗しました。接続状態とコントローラー応答を確認してください": {
      "en": "Position update failed. Check the connection and controller response.",
      "ja": "位置データ更新に失敗しました。接続状態とコントローラー応答を確認してください"
    },
    "位置データ更新エラー: {0}": {
      "en": "Position update error: {0}",
      "ja": "位置データ更新エラー: {0}"
    },
    "位置データ番号": {
      "en": "Position data number",
      "ja": "位置データ番号"
    },
    "位置データ番号は1〜65535で入力してください": {
      "en": "Enter a position data number from 1 to 65535.",
      "ja": "位置データ番号は1〜65535で入力してください"
    },
    "位置データ読取りエラー: {0}": {
      "en": "Position read error: {0}",
      "ja": "位置データ読取りエラー: {0}"
    },
    "使用する軸を1つ以上選択してください": {
      "en": "Select at least one axis.",
      "ja": "使用する軸を1つ以上選択してください"
    },
    "使用軸": {
      "en": "Selected axes",
      "ja": "使用軸"
    },
    "例: 0": {
      "en": "Example: 0",
      "ja": "例: 0"
    },
    "例: 300": {
      "en": "Example: 300",
      "ja": "例: 300"
    },
    "保存": {
      "en": "Save",
      "ja": "保存"
    },
    "停止": {
      "en": "Stop",
      "ja": "停止"
    },
    "停止 / Esc": {
      "en": "Stop / Esc",
      "ja": "停止 / Esc"
    },
    "入力した量だけ、現在位置から移動します。マイナス値も入力できます。": {
      "en": "Move from the current position by the entered amount. Negative values are allowed.",
      "ja": "入力した量だけ、現在位置から移動します。マイナス値も入力できます。"
    },
    "入力ポート（16点ずつ・1秒ごとに更新）": {
      "en": "Input ports (16 at a time, updated every second)",
      "ja": "入力ポート（16点ずつ・1秒ごとに更新）"
    },
    "再確認": {
      "en": "Confirm again",
      "ja": "再確認"
    },
    "再読み込み": {
      "en": "Reload",
      "ja": "再読み込み"
    },
    "出力を切り替える前に、対象ポートが汎用出力として割り付けられていること、": {
      "en": "Before switching an output, check that the target port is assigned as a general-purpose output,",
      "ja": "出力を切り替える前に、対象ポートが汎用出力として割り付けられていること、"
    },
    "出力ポート {0} の確認": {
      "en": "Confirm output port {0}",
      "ja": "出力ポート {0} の確認"
    },
    "出力ポート変更エラー: {0}": {
      "en": "Output port change error: {0}",
      "ja": "出力ポート変更エラー: {0}"
    },
    "出力ポート（16点ずつ・1秒ごとに更新）": {
      "en": "Output ports (16 at a time, updated every second)",
      "ja": "出力ポート（16点ずつ・1秒ごとに更新）"
    },
    "出力変更を確認できませんでした。通信ログを確認してください。": {
      "en": "Could not verify the output change. Check the communication log.",
      "ja": "出力変更を確認できませんでした。通信ログを確認してください。"
    },
    "出力状態の自動更新にはTCP接続が必要です。": {
      "en": "TCP connection is required for automatic output status updates.",
      "ja": "出力状態の自動更新にはTCP接続が必要です。"
    },
    "切断": {
      "en": "Disconnect",
      "ja": "切断"
    },
    "前の16点": {
      "en": "Previous 16",
      "ja": "前の16点"
    },
    "加速度": {
      "en": "Acceleration",
      "ja": "加速度"
    },
    "動作設定": {
      "en": "Motion settings",
      "ja": "動作設定"
    },
    "右から左へ移動するワークを計測します。": {
      "en": "Measure workpieces moving from right to left.",
      "ja": "右から左へ移動するワークを計測します。"
    },
    "各軸の移動量がプロトコルの範囲外です。": {
      "en": "An axis movement exceeds the protocol range.",
      "ja": "各軸の移動量がプロトコルの範囲外です。"
    },
    "各項目に有効な数値を入力してください。": {
      "en": "Enter a valid number in each field.",
      "ja": "各項目に有効な数値を入力してください。"
    },
    "四角いワークを検出していません": {
      "en": "No square workpiece detected",
      "ja": "四角いワークを検出していません"
    },
    "変更指令は受け付けられましたが、状態を再読取りできませんでした。": {
      "en": "The change command was accepted, but status could not be read back.",
      "ja": "変更指令は受け付けられましたが、状態を再読取りできませんでした。"
    },
    "実行": {
      "en": "Execute",
      "ja": "実行"
    },
    "実行にはTCP接続が必要です。コントローラー側の運転モードと": {
      "en": "TCP connection is required to execute. Check the controller operating mode and",
      "ja": "実行にはTCP接続が必要です。コントローラー側の運転モードと"
    },
    "実行指令を受け付けました。プログラム開始を確認しています…": {
      "en": "Command accepted. Checking program start…",
      "ja": "実行指令を受け付けました。プログラム開始を確認しています…"
    },
    "実行指令を確認できませんでした。接続状態と通信ログを確認してください。": {
      "en": "Could not verify the execution command. Check the connection and communication log.",
      "ja": "実行指令を確認できませんでした。接続状態と通信ログを確認してください。"
    },
    "実行状態を取得できませんでした。通信ログを確認してください。": {
      "en": "Could not read execution status. Check the communication log.",
      "ja": "実行状態を取得できませんでした。通信ログを確認してください。"
    },
    "実行状態を確認": {
      "en": "Check execution status",
      "ja": "実行状態を確認"
    },
    "平均  {0} mm/s": {
      "en": "Average  {0} mm/s",
      "ja": "平均  {0} mm/s"
    },
    "待受エラー": {
      "en": "Listener error",
      "ja": "待受エラー"
    },
    "必要なときは「実行状態を確認」を押してください。": {
      "en": "Use Check execution status when needed.",
      "ja": "必要なときは「実行状態を確認」を押してください。"
    },
    "指令を送信しています...": {
      "en": "Sending command...",
      "ja": "指令を送信しています..."
    },
    "指令を送信できませんでした。接続状態と元画面のログを確認してください。": {
      "en": "Could not send the command. Check the connection and the original screen log.",
      "ja": "指令を送信できませんでした。接続状態と元画面のログを確認してください。"
    },
    "指令エラー: {0}": {
      "en": "Command error: {0}",
      "ja": "指令エラー: {0}"
    },
    "接続エラー": {
      "en": "Connection error",
      "ja": "接続エラー"
    },
    "接続中: {0}": {
      "en": "Connected: {0}",
      "ja": "接続中: {0}"
    },
    "接続待ち...": {
      "en": "Waiting for connection...",
      "ja": "接続待ち..."
    },
    "接続機器が動作する可能性があります。ポート割付と周囲の安全を確認してください。": {
      "en": "Connected equipment may move. Check port assignments and the surrounding area.",
      "ja": "接続機器が動作する可能性があります。ポート割付と周囲の安全を確認してください。"
    },
    "接続機器とロボット周囲の安全を確認してください。": {
      "en": "Check the connected equipment and the area around the robot.",
      "ja": "接続機器とロボット周囲の安全を確認してください。"
    },
    "接続状態: {0}": {
      "en": "Connection status: {0}",
      "ja": "接続状態: {0}"
    },
    "接続設定エラー": {
      "en": "Connection settings error",
      "ja": "接続設定エラー"
    },
    "換算  {0} mm/px": {
      "en": "Scale  {0} mm/px",
      "ja": "換算  {0} mm/px"
    },
    "操作": {
      "en": "Controls",
      "ja": "操作"
    },
    "操作にはロボットとのTCP接続が必要です。": {
      "en": "TCP connection to the robot is required for operation.",
      "ja": "操作にはロボットとのTCP接続が必要です。"
    },
    "更新: {0}": {
      "en": "Updated: {0}",
      "ja": "更新: {0}"
    },
    "更新中…": {
      "en": "Updating…",
      "ja": "更新中…"
    },
    "更新値はX/Y/Zがmm、Rが度、位置分解能は0.001です。": {
      "en": "X/Y/Z are in mm, R is in degrees, and position resolution is 0.001.",
      "ja": "更新値はX/Y/Zがmm、Rが度、位置分解能は0.001です。"
    },
    "更新指令は受け付けられましたが、読戻しに失敗しました": {
      "en": "The update command was accepted, but readback failed.",
      "ja": "更新指令は受け付けられましたが、読戻しに失敗しました"
    },
    "未読取": {
      "en": "Not read",
      "ja": "未読取"
    },
    "未起動": {
      "en": "Not started",
      "ja": "未起動"
    },
    "次の16点": {
      "en": "Next 16",
      "ja": "次の16点"
    },
    "消去": {
      "en": "Clear",
      "ja": "消去"
    },
    "減速度": {
      "en": "Deceleration",
      "ja": "減速度"
    },
    "状態はIAI Protocol Bの213Hで取得します。実行指令後は自動確認し、": {
      "en": "Status is read using IAI Protocol B 213H. After the execution command, status is checked automatically,",
      "ja": "状態はIAI Protocol Bの213Hで取得します。実行指令後は自動確認し、"
    },
    "状態監視エラー: {0}": {
      "en": "Status monitoring error: {0}",
      "ja": "状態監視エラー: {0}"
    },
    "状態読取り": {
      "en": "Read status",
      "ja": "状態読取り"
    },
    "現在の状態": {
      "en": "Current status",
      "ja": "現在の状態"
    },
    "番号と座標を確認してから更新してください。": {
      "en": "Check the number and coordinates before updating.",
      "ja": "番号と座標を確認してから更新してください。"
    },
    "相対移動量": {
      "en": "Relative movement",
      "ja": "相対移動量"
    },
    "短辺  {0} mm": {
      "en": "Short side  {0} mm",
      "ja": "短辺  {0} mm"
    },
    "確認中...": {
      "en": "Checking...",
      "ja": "確認中..."
    },
    "移動距離  {0} mm": {
      "en": "Movement distance  {0} mm",
      "ja": "移動距離  {0} mm"
    },
    "移動距離: {0} mm / 速度: {1}": {
      "en": "Movement distance: {0} mm / Speed: {1}",
      "ja": "移動距離: {0} mm / 速度: {1}"
    },
    "移動量  {0} px": {
      "en": "Movement  {0} px",
      "ja": "移動量  {0} px"
    },
    "移動量・速度の設定": {
      "en": "Movement and speed settings",
      "ja": "移動量・速度の設定"
    },
    "経過時間  {0} ms": {
      "en": "Elapsed time  {0} ms",
      "ja": "経過時間  {0} ms"
    },
    "表示ポート: OUT {0}〜{1}": {
      "en": "Displayed ports: OUT {0}–{1}",
      "ja": "表示ポート: OUT {0}〜{1}"
    },
    "表示ポート: {0}〜{1}": {
      "en": "Displayed ports: {0}–{1}",
      "ja": "表示ポート: {0}〜{1}"
    },
    "計測データを待っています。Bridgeの更新版を使用してください。": {
      "en": "Waiting for measurement data. Use the updated Bridge.",
      "ja": "計測データを待っています。Bridgeの更新版を使用してください。"
    },
    "計測数  {0}": {
      "en": "Measurements  {0}",
      "ja": "計測数  {0}"
    },
    "読取りに失敗しました。接続状態と位置番号を確認してください": {
      "en": "Read failed. Check the connection and position number.",
      "ja": "読取りに失敗しました。接続状態と位置番号を確認してください"
    },
    "読取り・更新にはホーム画面でTCP接続してください。": {
      "en": "Connect via TCP on the home screen to read or update.",
      "ja": "読取り・更新にはホーム画面でTCP接続してください。"
    },
    "起動中...": {
      "en": "Starting...",
      "ja": "起動中..."
    },
    "軸1 (X)": {
      "en": "Axis 1 (X)",
      "ja": "軸1 (X)"
    },
    "軸2 (Y)": {
      "en": "Axis 2 (Y)",
      "ja": "軸2 (Y)"
    },
    "軸3 (Z)": {
      "en": "Axis 3 (Z)",
      "ja": "軸3 (Z)"
    },
    "軸4 (R)": {
      "en": "Axis 4 (R)",
      "ja": "軸4 (R)"
    },
    "送信中...": {
      "en": "Sending...",
      "ja": "送信中..."
    },
    "送信中…": {
      "en": "Sending…",
      "ja": "送信中…"
    },
    "通信ログ": {
      "en": "Communication log",
      "ja": "通信ログ"
    },
    "通信ログをクリップボードにコピーしました": {
      "en": "Communication log copied to clipboard",
      "ja": "通信ログをクリップボードにコピーしました"
    },
    "通信中...": {
      "en": "Communicating...",
      "ja": "通信中..."
    },
    "通信設定ファイル: {0}": {
      "en": "Communication config file: {0}",
      "ja": "通信設定ファイル: {0}"
    },
    "速度": {
      "en": "Speed",
      "ja": "速度"
    },
    "速度・加速度・減速度は0〜65535。0はコントローラー側のパラメーターを使用します。": {
      "en": "Speed, acceleration and deceleration range from 0 to 65535. Zero uses the controller parameters.",
      "ja": "速度・加速度・減速度は0〜65535。0はコントローラー側のパラメーターを使用します。"
    },
    "速度・加速度・減速度は0〜65535で入力してください": {
      "en": "Enter speed, acceleration and deceleration from 0 to 65535.",
      "ja": "速度・加速度・減速度は0〜65535で入力してください"
    },
    "速度・加速度・減速度は0〜65535で入力してください。": {
      "en": "Enter speed, acceleration and deceleration from 0 to 65535.",
      "ja": "速度・加速度・減速度は0〜65535で入力してください。"
    },
    "長辺  {0} mm": {
      "en": "Long side  {0} mm",
      "ja": "長辺  {0} mm"
    },
    "閉じる": {
      "en": "Close",
      "ja": "閉じる"
    },
    "開始を確認できません。未開始、または開始後すぐ終了した可能性があります。": {
      "en": "Start could not be confirmed. It may not have started, or it may have ended immediately.",
      "ja": "開始を確認できません。未開始、または開始後すぐ終了した可能性があります。"
    },
    "電源断後も保持する場合は、コントローラー側でフラッシュ保存が必要です。": {
      "en": "To retain changes after power loss, save to flash on the controller.",
      "ja": "電源断後も保持する場合は、コントローラー側でフラッシュ保存が必要です。"
    },
    "Feature": {
      "en": "Feature",
      "ja": "機能"
    },
    "Conveyor Speed": {
      "en": "Conveyor Speed",
      "ja": "コンベヤ速度"
    },
    "Mars Camera": {
      "en": "Mars Camera",
      "ja": "Mars カメラ"
    },
    "Bridge host": {
      "en": "Bridge host",
      "ja": "Bridge ホスト"
    },
    "Port": {
      "en": "Port",
      "ja": "ポート"
    },
    "Connect": {
      "en": "Connect",
      "ja": "接続"
    },
    "Disconnect": {
      "en": "Disconnect",
      "ja": "切断"
    },
    "Reset": {
      "en": "Reset",
      "ja": "リセット"
    },
    "Camera {0}": {
      "en": "Camera {0}",
      "ja": "カメラ {0}"
    },
    "Camera Bridge: {0}": {
      "en": "Camera Bridge: {0}",
      "ja": "Camera Bridge: {0}"
    },
    "Save this image as {0}": {
      "en": "Save this image as {0}",
      "ja": "この画像を {0} で保存"
    },
    "Saved: {0}": {
      "en": "Saved: {0}",
      "ja": "保存しました: {0}"
    },
    "Save failed: {0}": {
      "en": "Save failed: {0}",
      "ja": "保存に失敗しました: {0}"
    },
    "Save format: {0}   Folder: {1}": {
      "en": "Save format: {0}   Folder: {1}",
      "ja": "保存形式: {0}   フォルダー: {1}"
    },
    "App settings are still loading": {
      "en": "App settings are still loading",
      "ja": "アプリ設定を読み込み中です"
    },
    "BRIDGE ONLINE": {
      "en": "BRIDGE ONLINE",
      "ja": "BRIDGE 接続中"
    },
    "BRIDGE OFFLINE": {
      "en": "BRIDGE OFFLINE",
      "ja": "BRIDGE 未接続"
    },
    "Connected. Waiting for a PLC-triggered image...": {
      "en": "Connected. Waiting for a PLC-triggered image...",
      "ja": "接続済み。PLC トリガー画像を待っています..."
    },
    "Starting the bundled Python Bridge...": {
      "en": "Starting the bundled Python Bridge...",
      "ja": "同梱の Python Bridge を起動中..."
    },
    "Waiting for the Python Bridge connection...": {
      "en": "Waiting for the Python Bridge connection...",
      "ja": "Python Bridge の接続を待っています..."
    },
    "The bundled Bridge starts automatically with this application.": {
      "en": "The bundled Bridge starts automatically with this application.",
      "ja": "同梱の Bridge はアプリと同時に起動します。"
    },
    "Enter a valid host and port.": {
      "en": "Enter a valid host and port.",
      "ja": "有効なホストとポートを入力してください。"
    },
    "Captured: {0}": {
      "en": "Captured: {0}",
      "ja": "撮影日時: {0}"
    },
    "{0} × {1}   Frame {2}": {
      "en": "{0} × {1}   Frame {2}",
      "ja": "{0} × {1}   フレーム {2}"
    },
    "IAI SCARA Robot": {
      "en": "IAI SCARA Robot",
      "ja": "IAI SCARA ロボット"
    },
    "IAI SCARA Robot Controller": {
      "en": "IAI SCARA Robot Controller",
      "ja": "IAI SCARA ロボットコントローラー"
    },
    "I/O Control": {
      "en": "I/O Control",
      "ja": "I/O 制御"
    },
    "Global Flag": {
      "en": "Global Flag",
      "ja": "グローバルフラグ"
    },
    "Position Update": {
      "en": "Position Update",
      "ja": "位置更新"
    },
    "Send": {
      "en": "Send",
      "ja": "送信"
    },
    "Back": {
      "en": "Back",
      "ja": "戻る"
    },
    "ON": {
      "en": "ON",
      "ja": "ON"
    },
    "OFF": {
      "en": "OFF",
      "ja": "OFF"
    },
    "PRG No.": {
      "en": "PRG No.",
      "ja": "PRG No."
    },
    "{0} m/min": {
      "en": "{0} m/min",
      "ja": "{0} m/min"
    },
    "{0} mm/s": {
      "en": "{0} mm/s",
      "ja": "{0} mm/s"
    },
    "{0} ms": {
      "en": "{0} ms",
      "ja": "{0} ms"
    },
    "— mm/s": {
      "en": "— mm/s",
      "ja": "— mm/s"
    },
    "Language": {
      "en": "Language",
      "ja": "言語"
    },
    "English": {
      "en": "English",
      "ja": "English"
    },
    "Japanese": {
      "en": "Japanese",
      "ja": "日本語"
    },
    "Reload translations": {
      "en": "Reload translations",
      "ja": "翻訳を再読み込み"
    },
    "Translations reloaded": {
      "en": "Translations reloaded",
      "ja": "翻訳を再読み込みしました"
    },
    "Could not save language: {0}": {
      "en": "Could not save language: {0}",
      "ja": "言語を保存できませんでした: {0}"
    },
    "Could not load translations: {0}": {
      "en": "Could not load translations: {0}",
      "ja": "翻訳を読み込めませんでした: {0}"
    },
    "出力ポート {0} を {1} にします": {
      "en": "Set output port {0} to {1}",
      "ja": "出力ポート {0} を {1} にします"
    },
    "Global Flag {0} を {1} にします": {
      "en": "Set Global Flag {0} to {1}",
      "ja": "Global Flag {0} を {1} にします"
    },
    "通信中…": {
      "en": "Communicating…",
      "ja": "通信中…"
    },
    "実行中": {
      "en": "Running",
      "ja": "実行中"
    },
    "接続中": {
      "en": "Connected",
      "ja": "接続中"
    },
    "未接続": {
      "en": "Disconnected",
      "ja": "未接続"
    },
    "接続済み": {
      "en": "Connected",
      "ja": "接続済み"
    },
    "停止中": {
      "en": "Stopped",
      "ja": "停止中"
    },
    "異常": {
      "en": "Fault",
      "ja": "異常"
    },
    "成功": {
      "en": "Success",
      "ja": "成功"
    },
    "エラー": {
      "en": "Error",
      "ja": "エラー"
    },
    "未確認": {
      "en": "Unconfirmed",
      "ja": "未確認"
    },
    "出力ポート変更": {
      "en": "Change output port",
      "ja": "出力ポート変更"
    },
    "ポート": {
      "en": "Port",
      "ja": "ポート"
    },
    "移動": {
      "en": "Move",
      "ja": "移動"
    },
    "更新": {
      "en": "Update",
      "ja": "更新"
    },
    "読取り": {
      "en": "Read",
      "ja": "読取り"
    },
    "送信": {
      "en": "Send",
      "ja": "送信"
    },
    "確認": {
      "en": "Confirm",
      "ja": "確認"
    },
    "ログ": {
      "en": "Log",
      "ja": "ログ"
    },
    "接続": {
      "en": "Connect",
      "ja": "接続"
    },
    "動作中": {
      "en": "Operating",
      "ja": "動作中"
    },
    "通信ログをコピーしました": {
      "en": "Communication log copied",
      "ja": "通信ログをコピーしました"
    },
    "ログを保存しました: {0}": {
      "en": "Log saved: {0}",
      "ja": "ログを保存しました: {0}"
    },
    "ログ保存に失敗しました: {0}": {
      "en": "Log save failed: {0}",
      "ja": "ログ保存に失敗しました: {0}"
    },
    "起動中…": {
      "en": "Starting…",
      "ja": "起動中…"
    },
    "{0}  [{1}]": {
      "en": "{0}  [{1}]",
      "ja": "{0}  [{1}]"
    },
    "不足している項目: {0}": {
      "en": "Missing items: {0}",
      "ja": "不足している項目: {0}"
    },
    "bridgeフォルダーを作成できませんでした。書き込み権限とパスを確認してください。\n{0}": {
      "en": "Could not create the bridge folder. Check the path and write permissions.\n{0}",
      "ja": "bridgeフォルダーを作成できませんでした。書き込み権限とパスを確認してください。\n{0}"
    },
    "Python Camera Bridgeのファイルが不足しています。Bridge一式をこのフォルダーへコピーしてください。": {
      "en": "Python Camera Bridge files are missing. Copy the complete Bridge folder here.",
      "ja": "Python Camera Bridgeのファイルが不足しています。Bridge一式をこのフォルダーへコピーしてください。"
    },
    "このOSではTXT保存に対応していません。「ログをコピー」を使用してください。": {
      "en": "TXT saving is unavailable on this OS. Use Copy log.",
      "ja": "このOSではTXT保存に対応していません。「ログをコピー」を使用してください。"
    },
    "PRG No. {0} を実行します。\nロボットが動作する可能性があります。周囲の安全を確認してください。": {
      "en": "Run PRG No. {0}?\nThe robot may move. Check that the surrounding area is safe.",
      "ja": "PRG No. {0} を実行します。\nロボットが動作する可能性があります。周囲の安全を確認してください。"
    },
    "出力ポート {0} を{1}にします。\n\n接続機器が動作する可能性があります。ポート割付と周囲の安全を確認してください。": {
      "en": "Set output port {0} to {1}?\n\nConnected equipment may move. Check port assignments and the surrounding area.",
      "ja": "出力ポート {0} を{1}にします。\n\n接続機器が動作する可能性があります。ポート割付と周囲の安全を確認してください。"
    },
    "出力を切り替える前に、対象ポートが汎用出力として割り付けられていること、接続機器とロボット周囲の安全を確認してください。": {
      "en": "Before switching an output, verify that the port is assigned as a general-purpose output and that the connected equipment and robot area are safe.",
      "ja": "出力を切り替える前に、対象ポートが汎用出力として割り付けられていること、接続機器とロボット周囲の安全を確認してください。"
    },
    "MSEL-PCX4の位置データを1件ずつ読取り・更新します。更新値はX/Y/Zがmm、Rが度、位置分解能は0.001です。": {
      "en": "Read and update MSEL-PCX4 position records one at a time. X/Y/Z use mm, R uses degrees, and position resolution is 0.001.",
      "ja": "MSEL-PCX4の位置データを1件ずつ読取り・更新します。更新値はX/Y/Zがmm、Rが度、位置分解能は0.001です。"
    },
    "位置データの書込みはロボットの後続動作に影響します。番号と座標を確認してから更新してください。電源断後も保持する場合は、コントローラー側でフラッシュ保存が必要です。": {
      "en": "Writing position data affects subsequent robot movements. Check the number and coordinates before updating. Save to controller flash to retain changes after power loss.",
      "ja": "位置データの書込みはロボットの後続動作に影響します。番号と座標を確認してから更新してください。電源断後も保持する場合は、コントローラー側でフラッシュ保存が必要です。"
    },
    "状態はIAI Protocol Bの213Hで取得します。実行指令後は自動確認し、必要なときは「実行状態を確認」を押してください。": {
      "en": "Status is read using IAI Protocol B 213H. Status is checked automatically after execution. Use Check execution status when needed.",
      "ja": "状態はIAI Protocol Bの213Hで取得します。実行指令後は自動確認し、必要なときは「実行状態を確認」を押してください。"
    },
    "実行にはTCP接続が必要です。コントローラー側の運転モードとIAI Protocol B実行チャンネル設定も確認してください。": {
      "en": "TCP connection is required to execute. Check the controller operating mode and IAI Protocol B execution channel settings.",
      "ja": "実行にはTCP接続が必要です。コントローラー側の運転モードとIAI Protocol B実行チャンネル設定も確認してください。"
    },
    "Global Flagはコントローラー内部のフラグです。物理入力ポートは変化しません。SELプログラムが使用中の番号を確認してください。": {
      "en": "Global Flags are internal controller flags. Physical inputs do not change. Check which numbers are in use by SEL programs.",
      "ja": "Global Flagはコントローラー内部のフラグです。物理入力ポートは変化しません。SELプログラムが使用中の番号を確認してください。"
    },
    "Distance (mm)": {
      "en": "Distance (mm)",
      "ja": "距離（mm）"
    },
    "Enter a distance in mm": {
      "en": "Enter a distance in mm",
      "ja": "距離を mm で入力してください"
    },
    "Enter a distance greater than zero": {
      "en": "Enter a distance greater than zero",
      "ja": "0 より大きい距離を入力してください"
    },
    "Waiting for a valid speed": {
      "en": "Waiting for a valid speed",
      "ja": "有効な速度の計測を待っています"
    },
    "Estimated travel time: {0} ms": {
      "en": "Estimated travel time: {0} ms",
      "ja": "推定移動時間: {0} ms"
    },
    "Uses the current measured speed, assuming constant speed.": {
      "en": "Uses the current measured speed, assuming constant speed.",
      "ja": "現在の計測速度を使用し、一定速度として計算します。"
    },
    "Average speed: {0} mm/s": {
      "en": "Average speed: {0} mm/s",
      "ja": "平均速度: {0} mm/s"
    },
    "Current speed: {0} mm/s": {
      "en": "Current speed: {0} mm/s",
      "ja": "現在速度: {0} mm/s"
    },
    "Uses the measured speed, assuming constant speed.": {
      "en": "Uses the measured speed, assuming constant speed.",
      "ja": "計測速度を使用し、一定速度として計算します。"
    }
  }
}
''';
