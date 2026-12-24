# Spotless Bridge

[![Gradle Plugin Portal](https://img.shields.io/gradle-plugin-portal/v/io.github.pozafly.spotlessbridge)](https://plugins.gradle.org/plugin/io.github.pozafly.spotlessbridge)
[![JetBrains Marketplace](https://img.shields.io/badge/JetBrains-Marketplace-blue)](https://plugins.jetbrains.com/plugin/35218-spotless-bridge)
[![Verification](https://github.com/pozafly/spotless-bridge/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/pozafly/spotless-bridge/actions/workflows/verify.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

[English](README.md) | 한국어

**AI가 코드를 고칠 때도, IntelliJ에서 저장할 때도 매번 Gradle을 기다리지 않고 프로젝트의 Spotless 규칙으로 Java를 포맷합니다.**

Spotless Bridge는 프로젝트의 Spotless 포매터를 작은 백그라운드 daemon에 띄워 둡니다.
AI hook과 IntelliJ 플러그인은 `spotlessApply`를 실행하는 대신 이 daemon에 파일을 보내므로,
반복해서 포맷할 때 Gradle 설정 평가와 포매터 초기화를 건너뜁니다.

- **같은 규칙, 같은 결과.** 포매터 버전과 규칙은 기존 `spotless { java { ... } }` 설정을 그대로 따릅니다.
- **따로 관리할 것이 없습니다.** IDE 포맷 규칙을 맞추거나, 전역 서비스를 설치하거나, 파일을 커밋할 필요가 없습니다.
- **프로젝트마다 daemon 하나.** AI hook과 IntelliJ가 함께 쓰고, 프로젝트마다 자체 포매터 버전을 유지합니다.

## 왜 만들었나요?

IntelliJ에서 파일을 저장하거나 AI가 코드를 생성할 때마다 Spotless로 포맷을 맞추고 싶었습니다.
그런데 매번 `spotlessApply`를 호출하면 파일 하나만 바꿔도, Gradle daemon이 떠 있어도
Gradle 설정 평가와 태스크 실행을 기다려야 했습니다.

프론트엔드 도구는 이 문제를 상주 프로세스로 풉니다. TypeScript의
[tsserver](https://github.com/microsoft/TypeScript/wiki/Standalone-Server-%28tsserver%29)는 계속 떠 있으면서
에디터 요청에 응답하고, [Prettier VS Code 확장](https://github.com/prettier/prettier-vscode)은 프로젝트에 설치된
Prettier를 불러와 포맷합니다. Spotless Bridge는 같은 아이디어를 Spotless에 적용해,
**메모리를 조금 더 쓰는 대신 포맷할 때마다 기다리지 않게** 합니다.

## 성능

**0.2.0부터** Gradle 플러그인에 Rust CLI가 포함됩니다. Rust를 별도로 설치할 필요가 없습니다.

**daemon이 준비된 상태에서 AI hook 한 번에 22ms — `spotlessApply`보다 약 22배 빠릅니다.**
런처는 Gradle 플러그인에 포함된 Rust CLI를 사용하므로, hook이 JVM을 새로 띄우지 않고 daemon에 바로 요청합니다.

| 실행 경로 | 중앙값 (macOS ARM64) |
| --- | ---: |
| **AI hook** | **22ms** |
| `./gradlew spotlessApply` | 483ms |

포맷 결과는 `spotlessApply`와 바이트 단위까지 같았습니다. Bridge daemon이 없는 상태의 첫 hook은 1.56초 걸렸습니다.
속도는 프로젝트와 하드웨어에 따라 달라지며, [측정 조건과 원본 측정값](docs/benchmarks/native-2026-10-16.json)에서 확인할 수 있습니다.

## 빠른 시작

Spotless Java 포맷이 설정된 Gradle 프로젝트와 해당 프로젝트의 Gradle wrapper가 필요합니다.
최소 버전은 **Gradle 8.14.3, Spotless 8.0.0, JDK 17**이며, 허용 범위는
[요구 사항과 호환성](#요구-사항과-호환성)을 참고하세요.

### 1. 플러그인 적용

**0.2.4**를 배포 전에 사용하려면 [소스에서 빌드](docs/install-from-source.ko.md)한 뒤 로컬 저장소를 연결하세요.

**루트** `build.gradle`의 `plugins` 블록에 Spotless와 함께 Spotless Bridge를 추가합니다.

```groovy
plugins {
    id 'com.diffplug.spotless' version '8.10.2'   // 기존 Spotless
    id 'io.github.pozafly.spotlessbridge' version '0.2.4'
}
```

Kotlin DSL에서는 `id("io.github.pozafly.spotlessbridge") version "0.2.4"`를 추가합니다.
기존 Spotless 버전과 규칙은 그대로 두세요. 멀티 프로젝트 빌드라면 Bridge는 루트에 한 번만 적용하고,
각 모듈의 Spotless 설정은 건드리지 않아도 됩니다.

Spotless Bridge는 [Gradle Plugin Portal](https://plugins.gradle.org/plugin/io.github.pozafly.spotlessbridge)과
[Maven Central](https://central.sonatype.com/artifact/io.github.pozafly.spotlessbridge/spotless-bridge)에서 받을 수 있습니다.
Maven Central에는 **0.2.1부터** 구현체와 plugin marker를 함께 제공합니다.

Maven Central에서 Bridge를 받으려면 `settings.gradle` 또는 `settings.gradle.kts`의
`pluginManagement.repositories`에 `mavenCentral()`을 추가하세요. 기존 블록이 있으면 그 안에 추가하고,
없으면 설정 파일 맨 위에 아래 블록을 넣습니다. Groovy와 Kotlin DSL 모두 같은 문법입니다.

```groovy
pluginManagement {
    repositories {
        mavenCentral()
        gradlePluginPortal()
    }
}
```

`build.gradle`의 플러그인 ID와 버전은 그대로 사용합니다. 다른 플러그인에 필요한 저장소도 유지하세요.
내부 Nexus를 사용한다면 같은 `pluginManagement.repositories` 블록에 회사의 Maven Central 프록시 저장소를
설정하세요. 해당 저장소에서 marker와 구현체를 모두 받을 수 있어야 합니다.

### 2. 프로젝트 포맷

```sh
./gradlew spotlessBridgeApply
```

Spotless Java 대상 파일 전체를 포맷하며, 결과는 `spotlessApply`와 같습니다.
daemon은 첫 실행 때 자동으로 시작되므로 따로 띄울 필요가 없습니다.

### 3. AI 도구 연결

플러그인은 `.gradle/spotless-bridge/`에 작은 실행 스크립트(런처)를 만들고, 빌드나 IntelliJ Gradle 동기화처럼
Gradle이 실행될 때마다 최신 상태로 갱신합니다. 따로 설치하거나 커밋할 것은 없습니다.
AI 도구가 Java 파일을 수정한 뒤, 수정한 파일을 인자로 이 런처를 실행하게 하세요.

```sh
JAVA_HOME=/path/to/jdk .gradle/spotless-bridge/spotless-bridge \
  src/main/java/example/Customer.java \
  src/test/java/example/CustomerTest.java
```

- `JAVA_HOME`은 JDK 17 이상이어야 합니다. 런처가 Gradle을 실행해야 할 때만 사용합니다.
- Windows에서는 `.gradle\spotless-bridge\spotless-bridge.cmd`를 사용합니다.
- 작업이 끝날 때 실행되는 hook이라면 위 예시처럼 변경한 파일을 한 번에 넘기세요. 파일마다 따로 확인하지 않고 한꺼번에 처리합니다.

파일을 수정할 때마다 바로 포맷하고 싶다면, Claude Code의 `.claude/settings.json`에 `PostToolUse` hook을 추가하세요.
이 예시는 `jq`로 수정한 파일 경로를 읽으며, Claude Code 프로젝트 디렉터리가 Gradle 루트라고 가정합니다.

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "jq -r '.tool_input.file_path // empty' | grep '\\.java$' | tr '\\n' '\\0' | JAVA_HOME=/path/to/jdk xargs -0 \"$CLAUDE_PROJECT_DIR/.gradle/spotless-bridge/spotless-bridge\""
          }
        ]
      }
    ]
  }
}
```

다른 AI 도구도 같습니다. 변경한 Java 파일을 런처에 넘기면 됩니다.

설정은 여기까지입니다. 첫 요청에서 daemon이 시작되고, 이후 요청은 같은 daemon을 재사용합니다.

## AI hook 자세히 보기

**인자와 실행 위치**

- 인자는 각각 포맷할 파일이며, Gradle 루트 기준 상대 경로와 절대 경로 모두 쓸 수 있습니다.
  런처는 자기 위치로 Gradle 루트를 찾으므로 어느 디렉터리에서 실행해도 됩니다.
- 삭제된 파일은 빼고 실제로 있는 파일만 넘기세요. 파일 인자가 없으면 아무것도 하지 않습니다.
- 런처는 프로젝트에서 Gradle이 한 번 실행된 뒤에 생깁니다. 막 clone한 프로젝트라면
  아무 Gradle 명령이나 한 번 실행하거나 IntelliJ로 프로젝트를 여세요.

**동작 방식**

- 파일 여러 개를 한 번에 넘기면 설정과 daemon 상태를 묶음 전체에 대해 한 번만 확인합니다.
  새 파일이나 제외 파일 때문에 Gradle 갱신이 필요해도 파일마다가 아니라 묶음당 한 번만 실행합니다.
- 런처는 Gradle 플러그인에 포함되어 있으므로 Rust 설치나 별도 다운로드가 필요하지 않습니다.
- 오류는 `Spotless Bridge: file not found: <경로>`처럼 한 줄로 알리고 0이 아닌 종료 코드를 반환합니다.
  이때는 hook을 실패로 처리하세요.

**포맷한 뒤에는**

- `spotlessCheck`, 컴파일, 관련 테스트 같은 프로젝트의 기존 검증은 그대로 실행하세요.
- OpenRewrite를 함께 쓴다면 OpenRewrite를 먼저 실행해야 수정된 코드까지 포맷됩니다.

## IntelliJ IDEA

IntelliJ 플러그인은 **Reformat Code**를 실행하거나 Java 파일을 저장할 때 Spotless 규칙을 적용합니다.
AI hook과 같은 daemon을 사용합니다. AI hook과 Gradle 태스크는 IntelliJ 플러그인 없이도 쓸 수 있습니다.

[JetBrains Marketplace에서 Spotless Bridge를 설치](https://plugins.jetbrains.com/plugin/35218-spotless-bridge)하거나,
IntelliJ IDEA의 **Settings → Plugins → Marketplace**에서 **Spotless Bridge**를 검색하고 **Install**을 누르세요.
재시작 안내가 나오면 IDE를 재시작하세요.
[소스에서 빌드해 설치](docs/install-from-source.ko.md#2-intellij-플러그인-빌드와-설치)할 수도 있습니다.

**0.2.4**의 지원 버전은 IntelliJ IDEA **2025.3~2026.3**이며,
[IDE 호환성 검사 대상](docs/install-from-source.ko.md#게시-없이-동일-zip으로-여러-ide-검증)을 참고하세요.

**IDE 플러그인 설치 외에 프로젝트 설정도 필요합니다.** 프로젝트에 Gradle wrapper,
**8.14.3 이상 10.0 미만의 Gradle**, Java 포맷 규칙을 설정한 **Spotless 8.x**가 있어야 하며,
루트 프로젝트에 `io.github.pozafly.spotlessbridge` Gradle 플러그인 **0.2.4**를 적용해야 합니다.
[빠른 시작의 플러그인 적용 단계](#1-플러그인-적용)에서 Groovy/Kotlin DSL 예시를 참고한 뒤 Gradle을 동기화하세요.
각 모듈의 기존 Spotless 설정은 유지합니다. IDE 플러그인만 사용할 때는 AI hook 설정이 필요하지 않습니다.

IDE 플러그인을 설치하고 프로젝트를 준비한 뒤에는 다음과 같이 설정합니다.

1. **Settings → Tools → Spotless Bridge**에서 플러그인을 켭니다.
   Gradle과 포매터 요구 사항을 만족하는 JDK 17 이상 경로를 지정하세요. 비워 두면 프로젝트 SDK를 사용합니다.
   AI hook을 함께 쓴다면 같은 JDK를 사용하세요.
2. **Gradle root**를 비워 두면 각 Java 파일에서 가장 가까운 wrapper를 찾습니다. 필요하면 직접 지정하세요.
   AI hook을 함께 쓴다면 같은 루트를 사용하세요.
3. Java 소스 파일에서 **Reformat Code**를 실행하면 Spotless 규칙으로 포맷됩니다.
   첫 요청에서는 Gradle을 실행해 규칙을 읽고 daemon을 시작합니다.
4. 저장할 때 자동으로 포맷하려면 **Settings → Tools → Actions on Save → Reformat code**에서 **Java / Whole file**을 선택합니다.
   포맷 결과가 다시 바뀌지 않도록 다른 Java 포매터와 Optimize imports, Rearrange code, Code cleanup 저장 동작은 끄세요.

참고 사항:

- IntelliJ가 소스로 인식하고 Spotless 대상에 포함된, 쓰기 가능한 로컬 Java 파일만 처리합니다.
  선택 영역만 포맷하는 기능은 지원하지 않습니다.
- Safe Mode에서는 프로젝트를 신뢰하기 전까지 포맷하지 않습니다.
- 저장된 빌드 설정은 다음 포맷 요청에서 다시 읽습니다. 외부 설정 파일은 **Extra watched paths**에
  Gradle 루트 기준 경로를 한 줄에 하나씩 추가하세요. 수동으로 다시 읽으려면 플러그인 설정의
  **Reload Spotless configuration on next format**을 누르세요.

도움이 필요하면 [문제 해결](#문제-해결)을 확인하거나 [이슈를 등록](https://github.com/pozafly/spotless-bridge/issues)하세요.
IDE, Bridge, Gradle, JDK, Spotless 버전, 재현 단계, 오류 메시지를 함께 적어 주세요.
[소스 코드](https://github.com/pozafly/spotless-bridge)와 [변경 내역](CHANGELOG.md)은 GitHub에서 확인할 수 있습니다.

## 어떻게 동작하나요?

```text
프로젝트의 Gradle Spotless 설정
              |
              v
      프로젝트 공용 포맷 daemon
          /              \
         /                \
 IntelliJ 플러그인         AI hook
 Reformat / 저장         변경한 파일
```

1. 첫 요청에서는 프로젝트의 Gradle wrapper로 Spotless 설정을 읽고 daemon을 시작합니다.
2. 설정이 그대로이고 이미 알고 있는 대상 파일이면, 이후 요청은 Gradle 없이 daemon이 바로 처리합니다.
3. 설정이 바뀌었거나, 대상 목록에 없는 파일이거나, daemon이 꺼져 있으면 Gradle로 daemon을 시작하거나 갱신합니다.

daemon은 Gradle 루트마다 하나씩 실행되며, IntelliJ나 Gradle daemon과는 별개라서 IDE를 닫아도 hook 요청을 계속 처리합니다.
기본적으로 2시간 동안 요청이 없으면 종료되고, 다음 요청 때 다시 시작됩니다.
IntelliJ에서 이미 포맷 대상 여부를 확인한 파일을 같은 설정으로 다시 처리할 때는
daemon을 재시작해도 **Loading Spotless configuration** 알림이 뜨지 않습니다.

## Gradle 태스크

`./gradlew tasks`의 **SpotlessBridge tasks** 항목에서 볼 수 있습니다.

| 명령 | 동작 |
| --- | --- |
| `./gradlew spotlessBridgeApply` | Spotless Java 대상 파일 전체를 포맷합니다. 결과는 `spotlessApply`와 같습니다 |
| `./gradlew spotlessBridgeApply -PspotlessBridgeFiles=src/main/java/A.java,src/main/java/B.java` | 지정한 파일만 포맷합니다. Spotless 대상이 아닌 파일은 건너뜁니다 |
| `./gradlew spotlessBridgeApply -PspotlessBridgeFiles=changed-files.txt` | UTF-8 파일에 한 줄에 하나씩 적힌 파일을 포맷합니다 |
| `./gradlew spotlessBridgeStart` | daemon을 시작하거나 Spotless 설정을 다시 불러옵니다. 다른 태스크가 필요할 때 자동으로 실행합니다 |
| `./gradlew spotlessBridgeStatus` | daemon PID를 출력하며, 실행 중인 daemon이 없으면 `-1`을 출력합니다 |
| `./gradlew spotlessBridgeStop` | daemon을 종료합니다 |

경로는 Gradle 루트 기준 상대 경로나 절대 경로로 씁니다. 이 태스크들은 실행할 때마다 Gradle을 평가하므로,
AI hook에서는 런처를 사용하세요.

## 설정 변경

- 빌드 스크립트, Gradle 설정, wrapper 파일, `.editorconfig` 같은 포맷 설정 파일의 변경은 자동으로 감지합니다.
  환경 변수나 감지 대상 밖의 입력을 바꿨다면 `./gradlew spotlessBridgeStart`로 다시 불러오세요.
  IntelliJ에서 추가한 감지 경로는 그 IDE에만 적용됩니다.
- IDE와 hook 요청에는 같은 Gradle 속성과 환경을 사용하세요. 같은 Gradle 루트의 클라이언트는 가장 최근에 불러온 설정을 함께 씁니다.
- 제외된 파일은 수정하지 않습니다. 다만 대상 목록에 없는 파일은 Gradle 평가를 거치므로, 제외된 파일을 반복해서 넘기면 그때마다 다시 평가합니다.
  포맷할 Java 파일만 넘기세요.
- 생성 코드를 포맷하려면 소스 생성 작업을 먼저 실행하세요.

## 문제 해결

평소에는 daemon을 직접 관리할 필요가 없습니다.

- **daemon 확인:** Gradle 루트에서 `./gradlew spotlessBridgeStatus`를 실행하세요.
  `Spotless Bridge pid=<숫자>`를 출력하며, `-1`이면 실행 중인 daemon이 없다는 뜻입니다.
  IntelliJ와 hook이 같은 daemon을 쓰는지 보려면 양쪽에서 파일을 포맷한 뒤 PID가 같은지 확인하세요.
- **로그 확인:** 실행 정보와 로그는 `.gradle/spotless-bridge/`에 있습니다. 요청이 실패하면
  `daemon.log`, `worker.log`, `gradle-start-*.log`를 확인하세요. 이 디렉터리는 Git에 포함하지 마세요.
- **초기화:** 디렉터리를 지우기 전에 `./gradlew spotlessBridgeStop`으로 daemon을 먼저 종료하세요.

## 요구 사항과 호환성

| 도구 | 최소 버전 | 허용 범위 |
| --- | --- | --- |
| Gradle | 8.14.3 | 8.14.3 이상, 10.0 미만 |
| Spotless Gradle 플러그인 | 8.0.0 | 8.x |
| Gradle 실행 JDK | 17 | 17 이상이며, 사용하는 Gradle과 포매터가 지원하는 JDK |

허용 범위를 벗어나면 포맷하기 전에 중단하고, 감지한 버전과 허용 범위를 오류로 알려 줍니다.
범위 안이지만 [검증한 조합](#검증한-조합)에 없는 버전은 경고를 표시한 뒤 실행합니다.

**JDK**

- JDK 기준은 프로젝트의 Java 소스나 컴파일 toolchain이 아니라 **Gradle을 실행하는 JVM**입니다.
  터미널과 hook에서는 `JAVA_HOME`을, IntelliJ에서는 **Gradle JVM**을 확인하고,
  `org.gradle.java.home`이나 daemon JVM criteria를 지정했다면 그 설정도 확인하세요.
- 포매터가 Bridge보다 높은 JDK를 요구할 수 있습니다. 예를 들어 Google Java Format 1.30.0은 JDK 21이 필요합니다.
  Bridge는 프로젝트가 고른 포매터 버전을 낮추지 않고, 호환되지 않는다는 오류를 그대로 알려 줍니다.

**지원 범위와 제한**

- Bridge는 **Gradle 프로젝트의 Java 파일을 파일 단위로** 포맷합니다. Maven 지원은 준비 중이며, 다른 언어는 지원하지 않습니다.
- 0.2.0 native CLI는 Linux, macOS, Windows 각각의 x64와 ARM64에서 JDK 21과 Gradle 8.14.3으로 통합 검사를 통과했습니다.
  별도의 JDK와 Gradle 11개 조합 검사는 Linux와 macOS에서 실행합니다.
- Gradle configuration cache, isolated projects, Spotless `ratchetFrom`, 직렬화할 수 없는 포맷 단계는 지원하지 않습니다.
  빌드에서 configuration cache를 켜 두었다면 Bridge 태스크는 `--no-configuration-cache`로 실행하세요.
- Bridge는 Spotless 내부 API를 사용하므로, Spotless를 업그레이드하면 Bridge도 함께 업데이트해야 할 수 있습니다.

**보안**

- 신뢰하는 프로젝트에서만 사용하세요. 일반 Gradle 빌드와 마찬가지로 daemon도 프로젝트의 빌드 설정과 포매터 코드를 실행합니다.
  상태 디렉터리는 현재 사용자만 접근할 수 있고, 요청은 daemon마다 발급한 토큰으로 인증합니다.

### 검증한 조합

Bridge 0.2.0은 **JDK 17, 21**과 **Gradle 8.14.3, 8.14.6, 9.0.0, 9.8.1**의 모든 조합, 그리고 **JDK 25**와 **Gradle 9.8.1** 조합에서 검증했습니다.
각 조합에서 Spotless 8.10.2로 전체 회귀 검사를, Spotless 8.0.0으로 포맷 결과 일치 검사를 실행합니다.

## 변경 내역

버전별 변경 사항과 업그레이드 방법은 [CHANGELOG.md](CHANGELOG.md)를 참고하세요.

## 기여하기

소스에서 Bridge를 빌드하거나, 테스트를 실행하거나, 배포 전 변경 사항을 써 보려면 [소스에서 설치하기](docs/install-from-source.ko.md)를 참고하세요.
구현 상세와 회귀 검사는 [개발 안내](docs/maintenance.md)에 정리되어 있습니다.

## 라이선스

[MIT](LICENSE). Spotless와 프로젝트에서 사용하는 포매터 라이브러리에는 각각의 라이선스가 적용됩니다.
