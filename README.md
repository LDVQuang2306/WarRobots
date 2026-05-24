# WarRobots

Framework hook/runtime modification cho game War Robots viết bằng C / C++ / Objective-C++ với kiến trúc tách module rõ ràng cho ESP, loader và hook Unity.

## Tổng quan

Dự án này là một framework native dành cho môi trường Unity/IL2CPP với mục tiêu:

* Hook runtime của game
* Truy cập object Unity
* Vẽ ESP
* Quản lý offset / macro / obfuscation
* Tách riêng loader và core logic
* Build bằng Makefile tối giản

Repository sử dụng nhiều thành phần native low-level thay vì phụ thuộc framework ngoài.

---

## Cấu trúc thư mục

```text
WarRobots/
├── core/
│   ├── drawEsp/
│   ├── hack/
│   ├── ESP.h
│   ├── EspManager.h
│   ├── Macros.h
│   ├── MethodObfuscation.h
│   ├── VariableObfuscation.h
│   ├── Unity.h
│   └── include.h
│
├── libhook/
├── loader/
│   ├── init.h
│   └── init.mm
│
├── main/
├── private/
├── public/
└── Makefile
```

---

# Kiến trúc dự án

## `core/`

Chứa toàn bộ logic chính của runtime hack.

### `drawEsp/`

Module render ESP.

Có thể dùng cho:

* Box ESP
* Line ESP
* Distance ESP
* Health ESP
* Skeleton
* World To Screen

### `hack/`

Nơi xử lý gameplay logic hoặc memory interaction.

Ví dụ:

* Aim logic
* Entity iteration
* Player tracking
* Visibility check
* Runtime patch
* Memory write/read

### `ESP.h`

Định nghĩa các thành phần ESP.

Bao gồm:

* Struct render
* Hàm draw
* Entity state
* Screen projection

### `EspManager.h`

Manager quản lý toàn bộ ESP runtime.

Có thể chịu trách nhiệm:

* Update entity
* Cache object
* Render queue
* Toggle feature
* Draw cycle

### `Unity.h`

Wrapper cho Unity/IL2CPP.

Thông thường file kiểu này sẽ chứa:

* Vector2
* Vector3
* Quaternion
* Transform
* Camera
* GameObject
* Component
* MonoBehaviour
* WorldToScreen

### `Macros.h`

Macro tiện ích.

Ví dụ:

* Offset macro
* Logging macro
* Inline helper
* Branch helper
* Hook macro

### `MethodObfuscation.h`

Obfuscation cho tên method.

Mục tiêu:

* Giảm static detection
* Tránh signature scan
* Che string runtime

### `VariableObfuscation.h`

Obfuscation cho biến runtime.

Có thể dùng:

* XOR variable
* Runtime encoding
* Inline encrypt
* Fake variable layout

### `include.h`

Header tổng hợp import toàn bộ dependency nội bộ.

---

## `loader/`

Module inject/init.

### `init.mm`

Entry point Objective-C++.

Thường dùng cho:

* Constructor runtime
* Dispatch queue
* Hook initialization
* Delay startup
* Unity attach
* dylib bootstrap

### `init.h`

Khai báo loader interface.

---

## `libhook/`

Thư viện hook low-level.

Có thể chứa:

* MSHookFunction
* Inline hook
* Trampoline
* ARM64 patch
* Symbol resolve

---

## `main/`

Điểm khởi tạo chính của module.

Có thể chứa:

* Runtime bootstrap
* Feature startup
* Global initialization

---

## `private/` và `public/`

Phân tách header/public API.

* `public/`: interface export
* `private/`: implementation nội bộ

---

# Ngôn ngữ sử dụng

Repository chủ yếu dùng:

* C++
* Objective-C++
* C
* Makefile

Phù hợp cho:

* iOS tweak
* IL2CPP runtime
* Unity native hook
* dylib injection

---

# Build

## Yêu cầu

* Clang
* Theos hoặc môi trường build iOS native
* SDK iOS
* Make

## Build

```bash
make
```

Hoặc:

```bash
gmake
```

---

# Điểm nổi bật

* Kiến trúc tách module rõ ràng
* Runtime hook native
* Hỗ trợ Unity/IL2CPP
* Có lớp obfuscation riêng
* Có hệ thống ESP riêng
* Objective-C++ loader
* Tối ưu cho môi trường mobile native

---

# Mục tiêu repository

Repository tập trung vào:

* Reverse engineering
* Runtime analysis
* Unity native interaction
* Hook framework
* ESP rendering architecture
* Low-level mobile development

---

# Lưu ý

Project mang tính nghiên cứu kỹ thuật low-level/runtime architecture.

Người dùng cần hiểu:

* ARM64
* IL2CPP
* Unity internals
* Hooking
* Memory layout
* Objective-C runtime

---

# Repository

[GitHub Repository](https://github.com/LDVQuang2306/WarRobots?utm_source=chatgpt.com)
