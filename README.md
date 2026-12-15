# ジャービス風パーソナルアプリ（iOSネイティブ版）

Museを開かず、iPhone単体で動くジャービス風パーソナルアプリです。
SwiftUI製、iOS 17以降対応。女の子キャラは使わず、青いHUDと回転するリングのコアという
オリジナルの図形表現で構成しています（映画等の素材は使っていません）。

## 機能

- **ホーム**: アークリアクター風コア、挨拶ブリーフィング、残高、今月の収支、
  今日の支払い項目、今日の天気、トップニュース
- **家計簿**: 収入・支出の記録／編集／削除、残高、月合計、カテゴリ別集計グラフ。
  データは端末内（Documents/transactions.json）にのみ保存されます
- **ニュース**: 総合／ゲーム／エンタメ／経済／スポーツのカテゴリ切替。
  Google News RSS（APIキー不要）から取得し、タップで実記事を開きます
- **天気**: Open-Meteo（APIキー不要）。現在地または都市検索で地域変更、
  時間ごと24時間・7日分の予報
- **音声指示**: 日本語音声認識（Speechフレームワーク）で
  「コンビニで850円使った」「残高教えて」「今日の支払いは？」
  「天気教えて」「ゲームのニュース開いて」などに対応。
  返答は音声読み上げ（ON/OFF切替あり）。文字入力でも同じ指示ができます

ネットワークに接続できない場合は、各画面にエラーメッセージと再試行ボタンが出ます。

---

## iPhoneへ入れる方法（Macがない場合）

このプロジェクトの想定は **Macなし・Windows PCあり** です。経路は大きく2つあります。

| 経路 | 費用 | 必要なもの | 制約 |
| --- | --- | --- | --- |
| **A. 無料Apple ID＋AltStore（第一候補）** | 無料 | Windows PC、GitHubアカウント | 7日ごとに更新が必要。同時に有効化できるのは3アプリまで |
| B. Apple Developer Program＋クラウドビルド＋TestFlight | 年額99米ドル（Apple Developer Program） | GitHubアカウント等 | TestFlightビルドは90日で期限切れ。審査・登録作業あり |

まずは **A** で試すのが現実的です。

### 経路A: GitHub ActionsでIPAを作り、AltStoreで入れる（第一候補）

流れは「クラウドのMac（GitHub Actions）でビルド → 未署名IPAをダウンロード →
WindowsのAltServer＋iPhoneのAltStoreで、自分のApple IDで署名してインストール」です。

#### 手順1: GitHubにプロジェクトを置いてIPAを作る

1. GitHubアカウントを作り、新しいリポジトリを作成します（Privateで構いません）
2. このフォルダ（`jarvis-ios`）の中身をリポジトリにアップロードします。
   Gitが使える場合は通常のpush、使えない場合はGitHubのWeb画面で
   「uploading an existing file」からドラッグ＆ドロップでも構いません。
   ただし `.github/workflows/ios-build.yml` が含まれていることを確認してください
   （Webアップロードでは隠しフォルダが漏れることがあるので注意）
3. リポジトリの **Actions** タブを開き、**iOS Build (unsigned)** を選びます
   （push時に自動でも走ります）
4. 実行が終わったら、その実行結果ページ下部の **Artifacts** から
   `JarvisApp-unsigned-ipa` をダウンロードし、解凍して `JarvisApp-unsigned.ipa` を取り出します

> 補足: GitHub ActionsのmacOSランナーは、Publicリポジトリでは無料枠で使えます。
> Privateリポジトリでは無料枠の分数を消費し（macOSは消費倍率が高い）、
> 超過分は課金対象になります。料金体系は変わることがあるので、GitHubの料金ページで確認してください。
> コードを公開したくない場合はPrivateのまま、実行回数を抑えるのが無難です。

#### 手順2: WindowsにAltServerを入れる

1. Windowsに **iTunes** と **iCloud** を、Apple公式サイトから直接ダウンロードして
   インストールします（Microsoft Store版ではAltServerが正しく動かないことがあります。
   既にStore版が入っている場合は、公式サイト版への入れ替えが推奨されています）
2. AltStore公式サイト（altstore.io）から **AltServer for Windows** をダウンロードして
   インストールします。AltServerはタスクトレイ（時計横のアイコン）に常駐します
3. iPhoneをUSBケーブルでWindows PCに接続し、iPhone側で「このコンピュータを信頼」をタップします
4. iTunesでiPhoneを選び、**「Wi-Fi経由でこのiPhoneと同期」** にチェックを入れて適用します
   （これで、以降は同じWi-Fiにいる間、無線で更新できるようになります）

#### 手順3: iPhoneにAltStoreを入れる

1. Windows PCとiPhoneが同じWi-Fiに接続されていること（またはUSB接続中）を確認します
2. タスクトレイのAltServerアイコンをクリックし、
   **Install AltStore → 自分のiPhone** を選びます
3. 自分のApple IDとパスワードを入力します
   （AltStore公式の説明では、認証情報はAppleへの認証にのみ使われ、
   AltStore側のサーバーには送信されません。とはいえ、入力は必ず公式配布の
   AltServerに対してのみ行ってください）
4. iPhoneのホーム画面にAltStoreが現れたら、開く前に
   **設定 → 一般 → VPNとデバイス管理**（機種・iOSバージョンにより
   「プロファイルとデバイス管理」等の表記）で、自分のApple IDの
   デベロッパプロファイルを **信頼** します
5. iOS 16以降では、サイドロードしたアプリを動かすために
   **デベロッパモード** の有効化が必要になる場合があります。
   **設定 → プライバシーとセキュリティ → デベロッパモード** をオンにし、
   再起動後に確認ダイアログで有効化してください
   （デベロッパモードの項目は、AltStore等を一度インストールした後に表示されます）

#### 手順4: ジャービスのIPAを取り込む

1. 手順1でダウンロードした `JarvisApp-unsigned.ipa` をiPhoneに送ります
   （iCloud Drive、ファイル共有、メール添付など。iPhoneの「ファイル」アプリで
   見える場所に置いてください）
2. Windows PCでAltServerが起動していて、iPhoneと同じWi-Fiにいることを確認します
   （USB接続でも可）
3. iPhoneでAltStoreを開き、**My Apps** タブの **＋** をタップしてIPAファイルを選択します
4. 署名とインストールが終わると、ホーム画面に「ジャービス」が現れます
5. 必要に応じて、手順3-4と同様にプロファイルの信頼を行ってから起動します

#### 経路Aの制約（重要）

- **7日ごとの更新が必須**です。無料Apple IDで署名したアプリは7日で期限切れになり、
  そのままでは起動できなくなります。期限内にAltStoreの **My Apps → Refresh All** で
  更新してください（家計簿データは消えません）
- 更新には、**AltServerが起動したWindows PCとiPhoneが同じWi-Fiにいること**
  （またはUSB接続）が必要です。AltStoreのバックグラウンド更新が有効で、
  PCが起動していれば自動更新されることもありますが、確実なのは手動の Refresh All です
- 無料Apple IDでは、**同時に有効化できるサイドロードアプリは3つまで**です
  （AltStore自体も1つに数えます）。超える場合は古いものを無効化（Deactivate）してください
- Push通知、iCloud同期など一部の機能は無料署名では使えません
  （このアプリはそれらを使っていないので問題ありません）
- AltStore／AltServerはApple公式の配布手段ではありません。
  利用は自己責任で、必ず公式サイトから入手してください

### 経路B: Apple Developer Program＋クラウドビルド＋TestFlight

7日更新が面倒な場合や、安定して配布したい場合の経路です。

1. **Apple Developer Program** に加入します（年額99米ドル。日本円価格は加入時の表示を確認）
2. App Store Connectでアプリを登録し、Bundle IDを決めます
   （このプロジェクトの初期値は `com.example.jarvisapp` なので、
   自分専用のID、例 `com.yourname.jarvisapp` に変更してください。
   変更箇所は `JarvisApp.xcodeproj/project.pbxproj` の
   `PRODUCT_BUNDLE_IDENTIFIER`、またはGitHub Secretsの `APP_BUNDLE_ID` です）
3. Apple Distribution証明書（.p12）とApp Store用プロビジョニングプロファイル、
   App Store Connect APIキー（.p8）を作成します。
   これらの作成には通常MacのKeychain Access等が使われますが、
   証明書署名要求（CSR）はWindowsでもOpenSSL等で作成でき、
   Apple Developerサイトで証明書・プロファイルを発行できます
4. 同梱の `.github/workflows/ios-testflight.yml` の冒頭コメントに書かれた
   Secrets一式をGitHubリポジトリに登録し、Actionsから手動実行します
5. アップロードが成功すると、App Store ConnectのTestFlightにビルドが現れます。
   自分を内部テスターに追加すれば、iPhoneのTestFlightアプリからインストールできます

制約: TestFlightのビルドは **90日で期限切れ** になるため、定期的な再アップロードが必要です。
外部テスターへの配布にはBeta App Review（審査）があります。
クラウドビルドはGitHub Actions以外にCodemagic等のサービスでも可能ですが、
いずれも署名素材（証明書・プロファイル・APIキー）をSecretsとして登録する必要があります。

### 参考: Macがある場合

Macが使える場合は一番簡単です。

1. `JarvisApp.xcodeproj` をXcodeで開きます
2. 左のプロジェクト → **JarvisApp** ターゲット → **Signing & Capabilities** で
   「Automatically manage signing」にチェックし、**Team** に自分のApple ID
   （Personal Team）を選びます。Bundle Identifierが他と衝突する場合は変更します
3. iPhoneをUSB接続し、実行先にそのiPhoneを選んで ▶（Run）を押します
4. 初回はiPhone側でプロファイルの信頼とデベロッパモード有効化が必要な場合があります

無料Apple ID（Personal Team）の場合、経路Aと同じく **7日で期限切れ**、
同時有効アプリ3つまでの制約があります。
TestFlightやApp Storeへ出すにはApple Developer Programへの加入が必要です。

---

## プロジェクト構成

```
jarvis-ios/
├── JarvisApp.xcodeproj/          # Xcodeプロジェクト
├── JarvisApp/
│   ├── JarvisApp.swift           # アプリ入口
│   ├── ContentView.swift         # タブ構成
│   ├── HomeView.swift            # ホーム（残高・今日の支払い・天気・ニュース）
│   ├── VoiceCommandPanel.swift   # 音声指示パネル
│   ├── LedgerView.swift          # 家計簿
│   ├── NewsView.swift            # ニュース
│   ├── WeatherView.swift         # 天気
│   ├── Theme.swift               # HUDテーマ／アークリアクター風コア
│   ├── Models.swift              # データモデル
│   ├── TransactionStore.swift    # 家計簿の保存・集計
│   ├── WeatherService.swift      # Open-Meteo連携・位置情報
│   ├── NewsService.swift         # Google News RSS連携
│   ├── SpeechManager.swift       # 音声認識・読み上げ
│   ├── CommandProcessor.swift    # 音声／文字コマンド解釈
│   └── Assets.xcassets/          # アプリアイコン・アクセントカラー
├── .github/workflows/
│   ├── ios-build.yml             # 署名なしビルド確認＋未署名IPA生成
│   └── ios-testflight.yml        # 署名＋TestFlightアップロード（Secrets必須）
└── README.md
```

## 権限について

初回利用時に、以下の許可ダイアログが出ます（文言はプロジェクト設定に定義済み）。

- **マイク**: 音声で指示するため
- **音声認識**: 話した指示を文字に変換するため
- **位置情報**: 現在地の天気を表示するため（「現在地の天気にする」を押したときのみ）

許可しなくても、文字入力・都市検索など代替手段で主要機能は使えます。

## WidgetKitウィジェットについて

今回は本体のビルド可能性を優先し、ウィジェット拡張は含めていません。
追加する場合は、Xcodeで Widget Extension ターゲットを追加し、
App Groupで家計簿データ（transactions.json）を本体と共有する形が定番です。
ただしApp Group等のCapabilityは、無料Apple IDのサイドロードでは
制限を受けることがあるため、経路Aでは動作しない可能性があります。
ウィジェットを本格的に使うなら経路B（有料プログラム）での署名が前提になります。

## 既知の制約・注意

- このプロジェクトはLinux環境で作成されており、**コンパイル確認は未実施**です。
  最初のGitHub Actions実行（またはMacでのビルド）が実質の初回コンパイル確認になります。
  エラーが出た場合は、Actionsのログを確認してください
- ニュースはGoogle News RSS、天気はOpen-Meteoを利用しています。
  どちらもAPIキー不要ですが、提供元の仕様変更で取得できなくなる可能性があります
- 家計簿データは端末内のみに保存されます。アプリを削除するとデータも消えます。
  Muse内の試作版のデータは自動では引き継がれません
- 音声認識はiOSのSpeechフレームワークを利用します。
  認識精度や利用可否は端末・通信環境・Apple側の提供状況に依存します

<!-- build retry: 2026-12-15 -->
<!-- build retry 2: 2026-12-15 -->
