# 3Lines 런처 원본

## iOS 및 Android

모바일 아이콘의 도형은 [`app-icon.svg`](../../assets/branding/app-icon.svg), 앱과 시작 화면의 색상은 [`JournalPalette`](../../lib/core/theme/journal_palette.dart)에서 관리합니다. `sharp` 0.34.5를 사용할 수 있는 Node 환경에서 생성하거나 기존 파일을 검사합니다.

```sh
node tool/branding/generate_mobile_icons.cjs
node tool/branding/generate_mobile_icons.cjs --check
ruby test/tool/release/launcher_assets_test.rb
```

| 에셋 | 디자인 기준 |
| --- | --- |
| iOS 기본과 검색·설정 아이콘, Android 레거시 PNG | 숲색 바탕에 민트색 책등과 세 줄을 두고, 작은 크기에서도 간격이 보이도록 도형을 광학 보정합니다. |
| iOS 다크와 틴트 | 다크는 투명 바탕 위에 밝은 표식, 틴트는 회색조 표식을 사용해 시스템 처리를 받습니다. |
| Android 적응형과 테마 아이콘 | 108dp 레이어에서 표식이 48dp 이상을 차지하고, 원형 마스크에 잘리지 않도록 중앙 66dp 안전 영역에 맞춥니다. 두 버전에 같은 도형을 씁니다. |
| Android 상태 표시줄 | 24dp에서 책등과 세 줄이 붙어 보이지 않게 간격을 넓힌 흰색 표식을 사용합니다. |
| iOS 및 Android 시작 화면 | 밝은 종이색과 어두운 종이색 위에 약 52pt 또는 52dp 표식을 가운데 배치합니다. Android 12 이상도 같은 크기로 보이도록 288dp 캔버스 안에서 크기를 조정합니다. |
| 온보딩과 홈 위젯 | 온보딩 첫 장은 시작 화면과 같은 책등 표식을 첫 프레임부터 그립니다. iOS 및 Android 위젯은 밝은 종이색과 어두운 종이색, 강조색과 보조색을 앱과 공유합니다. Android 위젯 선택 화면은 작은 위젯 레이아웃을 미리 보여줍니다. |

## macOS, Windows 및 웹

`icon.json`의 기존 책등 도형을 macOS Swift와 CoreGraphics로 렌더링합니다.

```sh
swift tool/branding/generate_icons.swift
```

이 명령은 macOS 런처, 웹 파비콘과 설치 아이콘, Windows 6개 크기 ICO 및 기존 도형 기준 `previews/`를 갱신합니다.
