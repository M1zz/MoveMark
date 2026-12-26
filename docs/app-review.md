# 심사 답변 (2026.52.2 빌드 2, Guideline 2.1 정보 요청)

2026-12-26 첫 제출에 온 요청. 앱 결함이 아니라 신규 앱을 설명해 달라는 것이라 새 빌드는 필요 없다.
같은 글을 앱 심사 회신에 붙이고, 앱 심사 정보 ▸ 메모에는 `APPSTORE.md` 의 `## 심사 메모` 가 올라간다.

## 영상

2026-12-26 시뮬레이터(iPhone 17, iOS 27.0)에서 Release 빌드로 찍었다. 애플은 실기기 영상을 요구했으므로
답변에 시뮬레이터라고 밝혔다. 다시 요구하면 최신 iOS 실기기에서 같은 순서로 찍는다.

홈 화면에서 실행 → 앨범에서 고르기 → 옮기기 두 번과 빠른 입력 → 가리기 → 실행 취소 · 다시 실행
→ 회전 → 지시 목록 포함해서 공유 → 이미지 저장

## 답변

```
Hello,

Thank you for reviewing our app. Here is the information you asked for.

1. Screen recording
A screen recording is attached to our reply in App Store Connect. Please note that it was captured in the iOS Simulator (iPhone 17, iOS 27.0), not on a physical device. It uses the same source code as the submitted build. It starts with launching the app from the Home Screen and shows the typical user flow: choosing a photo, drawing two move instructions with labels, blurring an area, undo and redo, rotating the photo, and sharing the image with its instruction list. Taking a photo with the camera is not shown, because the Simulator has no camera. If you still need a recording from a physical device, please let us know and we will provide one. The app has no account registration, login or account deletion, and no paid content. Images a user marks up are not posted or shown to other users inside the app, so there is no reporting or blocking feature.

2. Purpose and audience
MoveMark turns a photo into clear visual instructions. It is for anyone who needs to show another person where something should go: people moving house, families organizing a room, and shop staff rearranging a display. "Put this over there" is hard to explain in words. In MoveMark the user drags once from an item to its new spot, and the app draws the arrow, the drop area, a number and a label. The result is one image, with an optional numbered to-do list below it, that the user can send to someone.

3. How to use the main features
No login, setup or sample file is needed. Any photo works.
- Open an image: tap Take a Photo, Choose from Library, or Paste Copied Image. You can also share an image to MoveMark from another app, such as Photos.
- Give an instruction: with the Move tool, drag from an item to where it should go. Type a note or tap a Quick Text suggestion, then tap Done.
- Add other marks: choose Arrow, Box, Circle, Text, Number, Blur or Spotlight in the bottom toolbar, and pick a color. Use Select to move, edit or delete a mark.
- Adjust the photo: pinch to zoom, or tap the Crop and Rotate button at the top. Undo and Redo are also at the top.
- Share: tap the share button, then Share Image Only or Share with Instruction List.
The camera is used only to take a photo in the app. Permission to add to Photos is used only when the user chooses Save Image in the share sheet.

4. External services
None. The app has no server, analytics, ads, authentication, payment processor, data provider or AI service. Images are edited on the device with Apple frameworks. They leave the app only when the user shares them through the system share sheet.

5. Regional differences
None. The app works the same way in all regions. Only the interface language changes (English and Korean).

6. Regulated industry and third-party material
Not applicable. The app is not in a regulated industry and includes no protected third-party material.

7. In-App Purchase
None. The app is free and has no purchases or subscriptions.

Thank you.
```
