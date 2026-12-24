# 옮겨줘 (MoveMark)

사진을 찍고 물건에서 놓을 자리까지 한 번 그으면 "이걸 여기로" 지시 이미지가 만들어지는 iOS 앱 프로토타입입니다.

## 실행

1. `MoveMark.xcodeproj`를 Xcode 16 이상에서 엽니다. 폴더 동기화 그룹 방식이라 파일을 추가하면 자동으로 포함됩니다.
2. Signing & Capabilities에서 Team을 고르고, 필요하면 Bundle ID(`com.leeo.movemark`)를 바꿉니다.
3. 다른 앱의 공유하기에서 '옮겨줘'를 고르면 그 이미지로 바로 편집이 열립니다. 앱 그룹 `group.com.leeo.movemark`을 씁니다.
4. 카메라는 실기기에서만 나타납니다. 시뮬레이터에서는 앨범이나 붙여넣기로 테스트하세요.

요구사항: iOS 17 이상, SwiftUI + Observation.

## 구조

| 파일 | 역할 |
|---|---|
| `Model/Annotation.swift` | 도구, 색상, 주석 모델(좌표는 0~1로 정규화) |
| `Model/EditorModel.swift` | 편집 상태, 실행 취소/다시 실행, 선택, 순서 |
| `Rendering/AnnotationRenderer.swift` | 화면과 내보내기에 함께 쓰는 그리기 코드와 히트 테스트 |
| `Rendering/ExportRenderer.swift` | 원본 해상도 내보내기와 지시 목록(범례) 합성 |
| `Model/Document.swift` | 사진과 주석 한 묶음. 회전, 자르기 |
| `Views/AnnotationCanvas.swift` | 한 손가락으로 그리기, 이동, 끝점 조절. 두 손가락으로 확대, 이동 |
| `Views/TouchSurface.swift` | 한 손가락과 두 손가락 터치를 가려 받는 면 |
| `Views/CropView.swift` | 자르기와 회전 화면 |
| `Views/EditorView.swift`, `EditorToolbar.swift`, `LabelEditorView.swift` | 편집 화면 UI |
| `Views/HomeView.swift` | 카메라, 앨범, 클립보드, 공유로 받은 이미지 입력 |
| `MoveMarkShare/` | 공유 확장. 받은 이미지를 앱 그룹에 놓고 앱을 연다 |
| `Shared/SharedInbox.swift` | 확장과 앱이 함께 쓰는 이미지 전달 자리 |

## Annotable과 다른 점

- **옮기기 도구**: 드래그 한 번으로 출발점 원, 휜 화살표, 도착 영역, 라벨을 함께 만듭니다.
- **지시 번호와 목록**: 옮기기와 번호 주석에 순서 번호가 자동으로 붙고, 공유할 때 이미지 아래에 번호별 지시 목록을 붙일 수 있습니다.
- **빠른 입력**: 라벨 시트에서 "여기로 옮겨주세요" 같은 문구를 한 번에 넣습니다.
- **잠금 기능 없음**: 모든 도구를 기본으로 제공합니다.

## 다음 후보

- 사진 앱 편집 확장(Photo Editing Extension)
- 프로젝트 저장과 다시 편집(현재는 내보내기 전용)
- 여러 장을 하나의 지시서로 묶기(이사, 정리, 매장 진열용)
