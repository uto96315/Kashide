# 今日の歌詞

運営が日付ごとに1件の投稿を選ぶ。クライアントは `dailyLyrics` を読むだけで、書き込みはしない。

歌詞がある日だけ、アプリを開いたときに全画面で表示する。閉じるとその日付は端末に記録し、同じ日は自動表示しない。タイムライン上には導線を置かない。ドキュメントが無い、または読み取りに失敗した日は何も出さない。

## 選曲

管理者（`yuto.mabe@gmail.com`）はマイページの「今日の歌詞を選ぶ」から、今日から6日先まで投稿を割り当てられる。

未設定のまま日本時間12:00になると、Cloud Functions がまだ使っていない投稿から1件を自動で選び、`source: auto` で保存する。

## 通知

`publishDailyLyric` が日本時間の毎日12:00に動く。

- タイトル: 今日の歌詞が届いています
- 本文: 今日は「歌詞の最初の行」
- data: `type=daily_lyric`, `dailyLyricId=YYYY-MM-DD`

同じ日付の通知は一度だけ送る。タップするとその日の全画面を開く。

## ドキュメント

コレクション: `dailyLyrics`  
ドキュメント ID: `YYYY-MM-DD`（例: `2026-12-04`）

| フィールド | 型 | 必須 | 説明 |
| --- | --- | --- | --- |
| `postId` | string | はい | 既存 `posts` の ID |
| `enabled` | bool | はい | `true` のときだけ表示する |
| `publishAt` | timestamp | いいえ | この時刻より前は表示しない |
| `backgroundKey` | string | いいえ | 下記の背景キー。無い場合は日付から固定で選ぶ |
| `notificationTitle` | string | いいえ | 通知配信（次段階）用。現時点では未使用 |
| `notificationBody` | string | いいえ | 同上 |
| `createdAt` | timestamp | いいえ | 運用メモ |
| `updatedAt` | timestamp | いいえ | 運用メモ |

同日のドキュメントを書き換えない限り、再起動しても同じ歌詞になる。翌日のドキュメントを先に作っても、その日付になるまで表示されない。閉じたあとは、その日の自動表示は行わない。

## 背景キー

`rainy_window` / `train_window` / `sea` / `town` / `morning` / `forest` / `night` / `after_rain`

## 投入例

Firebase Console で `dailyLyrics/2026-12-04` を作成する。

```json
{
  "postId": "既存の投稿ID",
  "enabled": true,
  "backgroundKey": "rainy_window"
}
```

ルールはログインユーザーの読取のみ。反映にはルールのデプロイが必要。
