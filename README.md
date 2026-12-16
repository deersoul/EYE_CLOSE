# 눈감아

귀신이 덮쳐오는 순간을 보고 이불을 끌어올리는 세로형 무한 생존 게임입니다. 갑작스러운 공포 장면과 화면 흔들림이 있습니다.

- 처음 세 번은 침대 끝, 천장, 옷장에서 한 번씩 무작위 순서로 나타납니다. 이후에는 직전 장소를 빼고 다시 섞습니다. 천장에서는 거꾸로 매달려 아래로 덮치고 옷장에서는 문 뒤로 사라졌다가 옆으로 튀어나오기도 합니다.
- 긴 머리 귀신, 가면 귀신, 백발 귀신, 천장에 매달리는 귀신이 등장합니다. 처음 세 번은 서로 다른 귀신이 나타나고, 그 후에도 같은 귀신이 연속으로 나오지 않습니다.
- 붉은빛과 손짓에는 속임수가 있습니다. 몸이 앞으로 덮쳐올 때 화면이나 마우스 왼쪽 버튼을 꾹 누르세요.
- 이불에 비친 손자국이 사라지면 손을 떼세요. 숨은 최대 3.1초이며 이불을 내리면 두 배 속도로 회복됩니다.
- 세 번째 공격부터 귀신이 가끔 이불을 잡아당깁니다. 손가락 그림이 뜨면 누르고 있던 손을 떼고 붉은 원이 사라지기 전에 화면을 연타하세요. 이지는 2.6초 안에 4번, 하드는 처음에는 2.2초 안에 5번, 후반에는 1.9초 안에 6번 눌러야 합니다. 연타 중에는 숨이 줄지 않고, 성공하면 자동으로 이불을 내립니다.
- 손을 뻗고 잠시 멈춘 뒤 몸이 앞으로 덮쳐오는 순간에 숨으면 빛을 하나 얻습니다. 일찍 숨으면 공격을 피할 수 있지만 빛을 얻지 못합니다.
- 한 판에서 빛을 다섯 개 모으면 시계가 멈춥니다. 아침을 맞아 해피엔딩을 보거나 기록에 계속 도전할 수 있습니다. 계속하기를 선택해도 살아 있는 동안 일시정지에서 아침을 선택할 수 있습니다.
- 생존 시간이 길어지면 반응할 시간과 쉬는 시간이 짧아지고, 헛동작과 이불을 누르는 시간이 늘어납니다.
- 이지 모드에서는 기존 공격 속도와 누르기, 숨 참기, 떼기 안내를 유지합니다. 하드 모드는 두 번 피한 직후부터 손을 뻗었다가 거두거나 손을 뻗은 채 오래 멈춥니다. 이때 미리 숨으면 숨이 부족할 수 있습니다. 네 번 피한 뒤에는 두 번 연속 속이기도 합니다. 여섯 번과 여덟 번 회피 시에도 공격 간격과 돌진 시간이 짧아집니다. 이후에도 생존 시간에 따라 난이도가 서서히 올라갑니다.
- 두 최고 기록과 이지 모드 설정은 기기 또는 브라우저 주소별로 저장됩니다. 예전 60초 버전의 기록은 새 점수에 합산하지 않습니다.
- 창을 바꾸면 일시정지합니다. 숨은 상태에서 멈췄다면 화면을 다시 꾹 눌러 재개하세요.

## 로컬 실행

Flutter 3.32.5와 Dart 3.8.1을 사용했습니다. 개발 중에는 `flutter run -d chrome`으로 실행할 수 있습니다.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn --pwa-strategy=none
python tools/subset_web_fonts.py local
python tools/serve.py
```

기본 실행 주소는 [http://127.0.0.1:8765/](http://127.0.0.1:8765/)입니다. 같은 Wi-Fi의 기기에서도 접속하려면 별도 터미널에서 아래 명령으로 두 번째 서버를 실행합니다.

```powershell
python tools/serve.py --lan 192.168.8.37/22
```

[Wi-Fi에서 플레이](http://192.168.8.37:8765/)할 수 있습니다. 두 번째 서버는 현재 Wi-Fi 서브넷에서만 접속을 허용합니다. PC의 주소가 바뀌면 명령의 IP와 접두사 길이를 새 값으로 바꿔 실행하세요. 두 서버 모두 `build/web`만 제공하며 게임을 다시 빌드하면 새로고침으로 반영됩니다.

## Android 배포

[스토어 소개 문구](docs/play-store-ko.txt)와 [개인정보처리방침 원문](docs/privacy-policy.txt)을 사용합니다. 원문을 수정하면 앱을 다시 빌드하고 웹도 다시 배포하세요.

릴리스 빌드에는 로컬의 `android/signing/eye-close-upload.jks`와 `android/signing/eye-close-signing.txt`가 필요합니다. 두 파일은 따로 안전하게 백업하고 Git에 추가하지 마세요. 새 개발 환경에서는 기존 파일을 같은 위치에 복원하세요. TXT는 Gradle에서 직접 읽는 Java 속성 파일입니다.

JDK 21 환경에서 `flutter build appbundle --release`를 실행하면 `build/app/outputs/bundle/release/app-release.aab`가 생성됩니다. 디버그 빌드에는 업로드 키가 필요하지 않습니다.

## Cloudflare 배포

[눈감아 플레이](https://deersoul6662.xyz/EYE_CLOSE) 페이지는 전용 Worker `deersoul-eye-close-game`에서 제공합니다. Windows에서 다음 명령을 차례로 실행합니다. 배포 전 `build/cloudflare`에 `EYE_CLOSE` 폴더만 있는지 확인하세요.

```powershell
flutter build web --release --no-web-resources-cdn --pwa-strategy=none --base-href /EYE_CLOSE/ --output build/cloudflare/EYE_CLOSE
python tools/subset_web_fonts.py cloudflare
npx.cmd --yes wrangler@4.168.0 deploy
```

[공유 경로 처리](cloudflare/worker.mjs)는 `/EYE_CLOSE`와 `/EYE_CLOSE/`에 각각 요청한 경로를 반영한 대표 주소와 og:url을 제공합니다. 쿼리 문자열이 붙은 공유 링크도 처리하도록 경로 패턴 끝에 별표를 사용합니다. 이름만 비슷한 다른 경로는 원래 서버로 전달합니다.

웹 글꼴 최적화는 Flutter SDK의 font-subset 도구로 빌드 복사본에만 적용됩니다. 문구를 수정하면 빌드 후 최적화도 다시 실행합니다. 장면을 점검할 때는 `flutter test tools/preview_test.dart`로 세 장소의 공격 단계별 화면을 `build/preview.png`에 출력할 수 있습니다.

## Android

메인 화면에서 뒤로가기를 누르면 안드로이드 기본 토스트가 표시됩니다. 2초 안에 다시 누르면 앱을 종료합니다. 다른 화면으로 이동하거나 앱을 백그라운드로 보내면 첫 입력은 취소됩니다. 게임 중에는 뒤로가기로 일시정지하며 이때 생존 시간과 숨 게이지도 멈춥니다.

Gradle 8.12와 호환되는 JDK 17을 사용합니다. Flutter가 JDK 25를 자동 선택하는 이 PC에서는 아래 명령으로 프로젝트 내에서만 JDK 17을 지정할 수 있습니다.

```powershell
flutter pub get
$env:JAVA_HOME = 'C:\Program Files\Java\jdk-17'
Set-Location android
.\gradlew.bat assembleRelease
```

설치 파일은 `build/app/outputs/flutter-apk/app-release.apk`입니다. 패키지 이름은 `com.deershop.eye_close`이며 기기 테스트를 위해 로컬 디버그 키로 서명합니다. 스토어 배포용 서명은 설정하지 않았습니다.

## 구성

- [진행 규칙](lib/night.dart)에서 경고, 공격, 호흡, 무작위 위치, 승패를 처리합니다.
- [침실 연출](lib/scene.dart)에서 시야, 이불, 그림자와 조명을 그립니다.
- [화면 구성](lib/interface.dart)과 [입력 및 수명 주기](lib/main.dart)를 분리했습니다.
- [이미지 제작 기록](docs/art.md)에 프롬프트를 남겼습니다. 효과음은 `python tools/sounds.py`로 다시 합성할 수 있습니다.
- 고운바탕과 고운돋움은 SIL Open Font License 1.1에 따라 포함했습니다. 라이선스는 [assets/fonts](assets/fonts)에 있습니다.
