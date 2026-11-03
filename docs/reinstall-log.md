# 재설치 기록

## 2026-11-03

- 설치 기기: iPhone 17 Air, iPhone 15 Plus
- 새 프로파일: `4faf23ca-e696-4313-a92e-cedabeccfbfe`
- 프로파일 생성: 2026-11-03 09:53 KST
- 프로파일 만료: **2026-11-10 09:53 KST**
- 두 기기 모두 잠겨 있어 첫 설치 시도는 실패했다. 잠금을 해제한 뒤 설치와 앱 확인이 완료됐다.
- 앱 컨테이너 식별자가 이전 기록과 같아 기존 앱 데이터가 유지된 것을 확인
- Xcode 캐시의 만료 프로파일을 `/private/tmp/sesac-attendance-profile-2026-10-25.mobileprovision`으로 옮긴 뒤 새 프로파일 발급

## 2026-10-25

- 앱: `com.lami.sesacattend` (새싹 출석 1.0)
- 서명 팀: `8Q4KR7LYAK` (무료 Apple 개발자 계정)
- 설치 기기: iPhone Air, iPhone 15 Plus
- 설치 방식: Xcode에서 서명한 iOS 앱을 `devicectl`로 같은 Wi-Fi를 통해 덮어 설치
- 새 프로파일: `4edea781-7415-4bd9-a4f5-cbcc53185bb5`
- 프로파일 생성: 2026-10-25 15:47 KST
- 프로파일 만료: **2026-11-01 15:47 KST**
- 기존 앱 데이터: 같은 앱 ID로 업데이트 설치. 각 기기의 앱 컨테이너 식별자가 재설치 전후 동일한 것을 확인
- 프로젝트 파일 변경: 없음

처음 다시 빌드했을 때 Xcode가 10월 19일 생성 프로파일을 재사용해 만료일이 10월 26일로 남아 있었다. 아래 Xcode 캐시 파일을 임시 위치로 옮긴 뒤 다시 빌드하자 새 7일 프로파일이 발급됐다.

```text
~/Library/Developer/Xcode/UserData/Provisioning Profiles/7de95ffc-7189-43cf-9f1f-8421beac41e7.mobileprovision
→ /private/tmp/sesac-attendance-profile-2026-10-19.mobileprovision
```

## 다음 재설치 순서

1. 두 iPhone을 Mac과 같은 Wi-Fi에 연결하고 잠금을 푼다. 기기 개발자 모드를 켜 두고, Xcode 계정이 로그인되어 있는지 확인한다.
2. 기기 ID를 확인한다. 기기 이름은 바뀔 수 있으므로 목록에서 iPhone Air와 iPhone 15 Plus의 현재 ID를 사용한다.

   ```sh
   xcrun devicectl list devices
   ```

3. 먼저 기기용 앱을 빌드한다.

   ```sh
   xcodebuild -project SesacAttend.xcodeproj -scheme SesacAttend \
     -destination 'generic/platform=iOS' \
     -derivedDataPath /private/tmp/sesac-attendance-derived \
     -allowProvisioningUpdates build
   ```

4. 새 빌드에 포함된 프로파일 ID와 만료일을 확인한다.

   ```sh
   APP=/private/tmp/sesac-attendance-derived/Build/Products/Debug-iphoneos/SesacAttend.app
   openssl cms -verify -inform DER -noverify -in "$APP/embedded.mobileprovision" \
     -out /private/tmp/sesac-attendance-profile.plist
   plutil -extract UUID raw -o - /private/tmp/sesac-attendance-profile.plist
   plutil -extract CreationDate raw -o - /private/tmp/sesac-attendance-profile.plist
   plutil -extract ExpirationDate raw -o - /private/tmp/sesac-attendance-profile.plist
   plutil -extract ProvisionedDevices json -o - /private/tmp/sesac-attendance-profile.plist
   ```

5. 만료일이 새로부터 7일이 아니라 기존 날짜로 나오면, 위에서 확인한 UUID의 Xcode 캐시 프로파일을 `/private/tmp`로 옮긴 뒤 3번부터 다시 진행한다. 백업 파일은 지우지 않아도 된다.

   ```sh
   mv "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles/<UUID>.mobileprovision" \
     "/private/tmp/sesac-attendance-profile-YYYY-MM-DD.mobileprovision"
   ```

6. 확인한 두 기기 ID를 넣어 새 빌드를 각각 설치한다.

   ```sh
   xcrun devicectl device install app --device "<iPhone-Air-ID>" "$APP"
   xcrun devicectl device install app --device "<iPhone-15-Plus-ID>" "$APP"
   ```

7. 설치 여부를 확인한다.

   ```sh
   xcrun devicectl device info apps --device "<기기-ID>" --bundle-id com.lami.sesacattend
   ```

   두 기기 모두 `새싹 출석`, `com.lami.sesacattend`, 버전 `1.0`이 나오면 완료다.

참고: 잠긴 기기는 개발자 디스크 이미지 마운트가 거부됐다. 잠금을 해제하고 화면을 켠 뒤 재시도하면 설치됐다. 앱 업데이트 설치는 기존 앱 컨테이너를 유지했다.
