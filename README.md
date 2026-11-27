# 夜道・防犯チェックマップ (YomichiSafety)

「引っ越し前の下見」と「毎日の帰宅時のお守り」の両方で使える、サーバー維持費ゼロ・ローカル完結型の防犯・夜道チェック iOS アプリです。

## 主な機能（Ver 1.0 MVP）

- **駆け込みスポットマップ (`MapKit`)**: 現在地周辺のコンビニ・交番・警察署・病院・24時間店舗を自動検索して表示。
- **自分のヒヤリハットメモ (`SwiftData`)**: 非公開・端末内完結の個人防犯メモを地図にピン留め。
- **ワンタップ緊急録音 (`AVFoundation`)**: バックグラウンド録音対応。日時・GPS座標・逆ジオコーディング住所を自動紐づけ保存（無料版：最大60秒・直近3件 / 有料版：無制限）。
- **撃退モード（防犯ブザー＋フラッシュライト）**: マナーモード貫通の大音量アラーム＋ライト点滅（録音モードとは排他制御）。
- **ダミー電話 (`FakeCallView`)**: オフライン `.m4a` 再生による独自ダークトーン通話風UI。受話口／スピーカー切替、近接センサー対応。
- **徒歩ルート安心度診断 (`MKDirections`)**: 駅〜物件間の徒歩ルート100m以内の安心スポット密度から A〜D ランクを自動判定。
- **買い切り課金 (`StoreKit 2`)**: 非消耗型プロダクト（`com.shirokumacamp.yomichisafety.pro.lifetime`）による制限解除と広告非表示。
- **多言語対応 (`xcstrings`)**: 日本語 (`ja`)、英語 (`en`)、中国語簡体字 (`zh-Hans`)、中国語繁体字 (`zh-Hant`) に対応。

## テスト実行

```bash
xcodebuild test \
  -project YomichiSafety.xcodeproj \
  -scheme YomichiSafety \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  CODE_SIGNING_ALLOWED=NO
```
