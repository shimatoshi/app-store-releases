# app-store-releases

自作アプリ配布用の manifest.json + APK 置き場。
`shimatoshi/app-store` の Storeアプリがここの `manifest.json` を読んでインストール済みバージョンと比較・更新する。

APK公開は `publish_apk.sh` にまとめられる。APKのversionCode/ABI・サイズ・SHA-256を検査してmanifestへ追記し、コミット・push後に同じversionのGitHub Releaseへアップロードする。

```sh
./publish_apk.sh app-store ../app-store/build/app-store.apk --changelog '変更内容'
./publish_apk.sh my-app my-app-arm64.apk --artifact armeabi-v7a=my-app-arm32.apk
```

`PUBLISH_RELEASE=1 ./build.sh` とすると、app-store自身のビルド後にこの公開処理も実行できる（GitHub CLIのログインが必要）。
