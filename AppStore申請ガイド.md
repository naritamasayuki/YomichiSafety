# App Store Connect 申請ガイド・提出用テンプレート（YomichiSafety）

App Store Connect での新規アプリ登録から審査提出までに必要な入力項目・設定内容をまとめています。

---

## 1. アプリ基本情報

- **プラットフォーム:** iOS
- **アプリ名（日本語）:** 夜道防犯マップ - 帰宅サポート
- **アプリ名（英語）:** Yomichi Safety - Night Walk Map
- **Bundle ID:** `com.shirokumacamp.yomichisafety`
- **SKU:** `YOMICHI_SAFETY_001`
- **カテゴリ:** ライフスタイル / ユーティリティ（または ナビゲーション）

---

## 2. ストア説明文（コピペ用）

### 日本語
> 「引っ越し前の下見」と「毎日の帰宅時のお守り」の両方で使える、ローカル完結型の夜道・防犯チェックマップです。
>
> 【主な機能】
> ・周辺の駆け込みスポット表示：現在地周辺のコンビニ、交番・警察署、病院、24時間店舗をマップ上に自動表示。
> ・駅〜物件の徒歩ルート安心度診断：徒歩ルート100m以内にある安心スポットの密度から A〜D ランクで自動評価し、複数物件を比較保存できます。
> ・ワンタップ緊急録音／動画撮影：赤い「REC」表示による抑止力とともに、日時・GPS座標・住所を自動紐づけして端末内に保存し、家族等へすぐ共有できます。
> ・防犯ブザー＆フラッシュライト：マナーモード貫通の大音量アラームとライト点滅で周囲に異変を知らせます。
> ・ダミー通話：3パターンのボイスと着信タイマーで、自然な通話風画面を演出できます。
> ・個人のヒヤリハットメモ：暗い道や危険箇所を非公開の個人メモとして地図にピン留めできます。
>
> 【免責事項】
> 本アプリは安全を保証するものではありません。安心度ランクは地図上の施設情報に基づく参考値であり、街灯や治安のリアルタイム状況を保証しません。緊急時は速やかに110番通報してください。

### 英語（English）
> Yomichi Safety is a privacy-first personal night-walk and safety map app for both checking routes before moving and staying prepared on daily walks home.
>
> Key Features:
> - Nearby Safe Spots: Automatically displays convenience stores, police boxes/stations, hospitals, and 24-hour stores around you.
> - Walking Route Safety Check: Evaluates walking routes from stations to destinations (Rank A–D) based on nearby safe spot density and lets you save comparisons.
> - One-Tap Emergency Audio & Video Recording: Displays a clear "REC" indicator for deterrence while saving recordings locally with timestamp, GPS coordinates, and address.
> - Security Buzzer & Flashlight: Loud alarm (bypasses silent mode) and flashing light.
> - Fake Call: Realistic dark-tone call screen with multiple voice patterns and call timer options.
> - Private Safety Memos: Pin personal notes about dark streets or caution spots locally on your device.
>
> Disclaimer: This app does not guarantee personal safety. Route safety ranks are estimated from public map POIs. In an emergency, call local emergency services immediately.

---

## 3. App のプライバシー（App Privacy）申告

AdMob（Google Mobile Ads SDK）および ATT を実装しているため、以下の通り申告します：

- **データ収集の有無:** 「はい、このアプリからデータを収集します」
- **収集するデータ:**
  1. **位置情報（おおよその位置情報）**: 用途「サードパーティの広告」（AdMob SDK による配信最適化）※現在地録音・マップ表示自体は端末内完結で外部送信なし。
  2. **識別子（デバイスID / IDFA）**: 用途「サードパーティの広告」、トラッキングに使用「はい（ATT 許可時）」。
  3. **使用状況データ（製品のインタラクション・広告データ）**: 用途「サードパーティの広告」「アナリティクス」。
  4. **診断データ（クラッシュデータ・パフォーマンスデータ）**: 用途「アプリの最適化」。

---

## 4. App Store 審査メモ（App Review Notes）

審査リジェクトを防ぐため、App Review Information の「Notes」欄に以下を記載してください：

```text
This app is a personal night-walk safety utility.
1. Emergency Recording (Audio/Video): Always displays a prominent red "REC" indicator on screen while recording, designed strictly for deterrence and personal evidence preservation (no hidden/stealth recording).
2. Fake Call Feature: Uses a custom dark-tone UI (not mimicking the native iOS CallKit screen) and family/friend voice scripts only (never impersonates police or officials).
3. Background Audio: Enabled solely to continue emergency audio recording if the user locks their screen while walking.
4. In-App Purchase: One-time non-consumable purchase ("com.shirokumacamp.yomichisafety.pro.lifetime") unlocks unlimited recording duration/history, unlimited route evaluations, extra fake call voices/timers, and removes banner ads.
```

---

## 5. アプリ内課金（StoreKit 2）の設定

App Store Connect の「アプリ内課金」から以下を作成し、アプリ提出時に紐付けてください：
- **種類:** 非消耗型（Non-Consumable）
- **製品 ID:** `com.shirokumacamp.yomichisafety.pro.lifetime`
- **参照名:** `Pro Lifetime Unlock`
- **価格:** 480円（Tier 相当）
