<div align="center">

# Kotlin Spring Modulith Template

**Kotlin, Spring Boot, Spring Modulith로 만든 프로덕션 지향 모듈러 모놀리스 템플릿**

[![CI](https://github.com/hyunolike/kotlin-spring-modulith-template/actions/workflows/ci.yml/badge.svg)](https://github.com/hyunolike/kotlin-spring-modulith-template/actions/workflows/ci.yml)
[![Kotlin](https://img.shields.io/badge/Kotlin-2.5-7F52FF?logo=kotlin&logoColor=white)](https://kotlinlang.org)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-4.2-6DB33F?logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![Spring Modulith](https://img.shields.io/badge/Spring%20Modulith-2.2-6DB33F?logo=spring&logoColor=white)](https://spring.io/projects/spring-modulith)
[![JDK](https://img.shields.io/badge/JDK-21-437291?logo=openjdk&logoColor=white)](https://openjdk.org/projects/jdk/21/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-17-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

[English](README.md) | **한국어**

</div>

---

<table>
<tr>
<td width="38%" align="center">
<img width="260" alt="Spring Modulith module diagram" src="https://github.com/user-attachments/assets/a1403171-6f70-4fe2-8143-eb5b91cc013d" />
</td>
<td width="62%" valign="top">
패키지 경계가 곧 모듈 경계이며, 이 규칙은 테스트로 강제됩니다.
모듈 간 통신은 파사드 인터페이스(동기)와 도메인 이벤트(비동기)로만 허용되어,
모놀리스의 단순함을 유지하면서 마이크로서비스 수준의 경계를 얻을 수 있습니다.
</td>
</tr>
</table>



## 목차

- [주요 기능](#주요-기능)
- [시작하기](#시작하기)
- [프로젝트 구조](#프로젝트-구조)
- [모듈 간 통신](#모듈-간-통신)
- [새 모듈 추가하기](#새-모듈-추가하기)
- [테스트](#테스트)
- [설정 프로파일](#설정-프로파일)
- [기여하기](#기여하기)
- [라이선스](#라이선스)
- [참고 자료](#참고-자료)

## 주요 기능

- 🧱 **강제되는 모듈 경계** — `ApplicationModules.verify()`가 경계 위반·순환 의존을 빌드 실패로 잡아냄
- 🚦 **기동 시 검증** — 애플리케이션 부팅 시에도 동일한 모듈 검증 실행(`spring-modulith-runtime`); 경계가 깨진 아키텍처는 런타임에 도달하지 못함
- 🔄 **두 가지 통신 패턴 기본 제공** — 동기 파사드 호출과 비동기 도메인 이벤트를 실제 동작하는 `member`/`order` 모듈로 시연
- 📬 **신뢰할 수 있는 이벤트** — Event Publication Registry가 모든 이벤트를 `event_publication` 테이블에 기록하고, 실패한 이벤트는 주기적으로 다시 제출(다중 인스턴스에서도 한 번만, 시도 횟수 제한)하며 완료된 이벤트는 보관 후 정리
- 🧪 **모듈 단위 테스트** — `@ApplicationModuleTest`로 모듈 하나만 부트스트랩, `Scenario` DSL로 이벤트 흐름 검증, Testcontainers PostgreSQL 사용
- 📐 **살아있는 아키텍처 문서** — Modulith `Documenter`가 코드에서 C4/PlantUML 다이어그램과 모듈 캔버스를 자동 생성
- 🛡️ **일관된 API 계층** — 전역 예외 처리(Spring MVC의 404/405/400도 500으로 뭉개지 않고 그대로 매핑), 통일된 `ApiResponse<T>` 응답 포맷, 목록 API용 `PageQuery` / `PageResponse`, Swagger UI
- 🗄️ **모듈별로 버전 관리되는 스키마** — Flyway 마이그레이션이 스키마를 소유하며 모듈마다 폴더(`db/migration/<모듈>`)와 이력 테이블을 따로 둠. 모든 프로파일에서 `ddl-auto=validate`, 시각 컬럼은 전부 `timestamptz`
- 🔭 **관측성** — 모든 로그에 요청 ID와 OpenTelemetry 추적 ID 기록(비동기 리스너 포함), W3C `traceparent` 전파, `prod`에서는 한 줄 JSON(ECS) 로그
- 📦 **컨테이너 이미지** — 계층형 jar를 쓰는 멀티 스테이지 `Dockerfile`, root가 아닌 사용자로 실행
- 🧹 **코드 품질 게이트** — ktlint, detekt 빌드 통합
- 🐳 **설정 없는 로컬 실행** — `compose.yaml` + spring-boot-docker-compose로 PostgreSQL 자동 기동

## 시작하기

### 사전 요구사항

- Docker (로컬 PostgreSQL 및 Testcontainers용)
- JDK 21 — 없으면 Gradle 툴체인이 자동 다운로드

### 실행

```bash
./gradlew bootRun
```

`compose.yaml`의 PostgreSQL이 자동으로 시작됩니다. 이후 접속:

- Swagger UI: http://localhost:8080/swagger-ui.html
- 헬스 체크: http://localhost:8080/actuator/health

### API 사용해보기

```bash
# 회원 등록
curl -X POST localhost:8080/api/v1/members \
  -H 'Content-Type: application/json' \
  -d '{"name":"홍길동","email":"hong@example.com"}'

# 주문 생성 (order 모듈이 MemberApi로 회원을 검증)
curl -X POST localhost:8080/api/v1/orders \
  -H 'Content-Type: application/json' \
  -d '{"memberId":1,"productName":"키보드","amount":120000}'

# 회원 탈퇴 → MemberDeactivatedEvent → 주문이 비동기로 취소됨
curl -X POST localhost:8080/api/v1/members/1/deactivate
curl "localhost:8080/api/v1/orders?memberId=1"   # status: CANCELLED
```

목록 API는 페이지로 나눠 응답합니다. `?page=0&size=20`이 기본값이고 `size`는 100까지
허용합니다. `data` 안에 `content`, `page`, `size`, `totalElements`, `totalPages`,
`hasNext`가 담깁니다.

### 컨테이너로 실행

```bash
docker build -t kotlin-spring-modulith-template .

docker run --rm -p 8080:8080 \
  -e DB_URL=jdbc:postgresql://<host>:5432/template \
  -e DB_USERNAME=template -e DB_PASSWORD=template \
  kotlin-spring-modulith-template
```

이미지는 `prod` 프로파일로 실행됩니다. 기동할 때 Flyway가 데이터베이스를 마이그레이션하고,
로그는 한 줄 JSON으로 남으며, Swagger UI는 꺼져 있습니다. 테스트와 정적 분석은 CI가 맡고
이미지 빌드는 jar만 만듭니다.

운영 이미지를 로컬에서 검증하려면 Docker와 함께 Bash, curl, Python 3를 준비하고 실행합니다.

```bash
./scripts/verify-container.sh kotlin-spring-modulith-template
```

검증 스크립트는 메모리에 새 PostgreSQL 17 데이터베이스를 만들고 전용 Docker 네트워크와
임의의 로컬 포트에서 앱을 실행합니다. 헬스 체크, root가 아닌 사용자로 실행되는지,
운영 API 문서 비활성화, 회원 등록 → 주문 → 비활성화 → 비동기 주문 취소를 확인합니다.
성공하거나 실패하거나 중단되면 이번 실행에서 만든 컨테이너와 네트워크를 정리합니다.
로컬 데이터베이스는 사용하지 않습니다. CI도 빌드와 테스트가 통과한 뒤 같은 검증을 실행합니다.

인증 방식은 이 템플릿을 사용하는 애플리케이션에서 선택합니다. 예제 회원 및 주문 API는
인증 정보를 요구하지 않습니다.

## 프로젝트 구조

```
com.template
├── TemplateApplication.kt     # 루트: 전역 인프라 설정 (@EnableAsync, @EnableScheduling, @Modulithic 등)
├── shared/                    # 공유 모듈 (OPEN) — 공통 응답, 예외, 설정
│   ├── request/               #   PageQuery (목록 API 쿼리 파라미터)
│   ├── response/              #   ApiResponse, ErrorResponse, PageResponse
│   ├── error/                 #   ErrorCode, BusinessException, GlobalExceptionHandler
│   ├── domain/                #   BaseTimeEntity (JPA Auditing)
│   └── config/                #   OpenAPI, 요청 ID 필터, 추적, 이벤트 레지스트리 운영 작업
├── member/                    # 회원 모듈
│   ├── MemberApi.kt           #   파사드 인터페이스        (공개)
│   ├── MemberInfo.kt          #   공개 DTO                (공개)
│   ├── MemberStatus.kt        #   공개 enum               (공개)
│   ├── MemberDeactivatedEvent.kt  # 도메인 이벤트          (공개)
│   ├── application/           #   유스케이스               (은닉)
│   ├── domain/                #   엔티티, 리포지토리        (은닉)
│   └── presentation/          #   컨트롤러, DTO           (은닉)
└── order/                     # 주문 모듈 (member에 단방향 의존)
    ├── OrderInfo.kt / OrderStatus.kt
    ├── application/           #   OrderService, MemberEventListener
    ├── domain/
    └── presentation/
```

각 모듈은 **루트 패키지만 다른 모듈에 노출**됩니다 (파사드 인터페이스, 공개 DTO,
이벤트). `application` / `domain` / `presentation` 하위 패키지는 Spring Modulith
기본 규칙으로 은닉되며, 다른 모듈에서 import하면 `ModularityTests`가 실패합니다.

## 모듈 간 통신

| 패턴 | 방법 | 이 템플릿의 예시 |
|---|---|---|
| 동기 호출 | 상대 모듈 루트의 파사드 인터페이스 | `OrderService` → `MemberApi.getMember()` |
| 비동기 통지 | 도메인 이벤트 + `@ApplicationModuleListener` | `MemberDeactivatedEvent` → order 모듈이 해당 회원 주문 취소 |

컴파일 의존은 한 방향으로만 향하고, 비즈니스 흐름은 런타임에 이벤트로 되돌아옵니다:

```mermaid
graph LR
    order["📦 order"]
    member["📦 member"]
    shared["📦 shared (OPEN)"]

    order -- "MemberApi 호출<br/>(컴파일 의존, 동기)" --> member
    member -. "MemberDeactivatedEvent<br/>(런타임, 비동기)" .-> order
    order --> shared
    member --> shared
```

> **핵심 규칙:** 이벤트 소비자는 발행자의 이벤트 타입에 컴파일 의존합니다.
> 순환을 피하려면 동기 호출과 이벤트 소비가 **같은 방향**이어야 합니다 —
> 이 템플릿에서는 엄격하게 `order → member` 단방향입니다.

이벤트는 Event Publication Registry(`event_publication` 테이블)에 저장됩니다.
리스너가 실패하면 기록이 `FAILED`로 남고, `EventPublicationMaintenance`가 주기적으로
다시 제출합니다(`template.events.resubmission.*`). 재제출은 DB에서 원자적으로 선점하므로
인스턴스가 여러 대여도 같은 이벤트를 두 번 실행하지 않고, `max-attempts`를 채우면 멈추므로
처리할 수 없는 이벤트가 무한히 재시도되지 않습니다. 처리 도중 멈춘 발행 건(인스턴스 종료 등)은
`spring.modulith.events.staleness.*` 설정이 `FAILED`로 바꿉니다. 따라서 리스너는 같은 이벤트를
두 번 받아도 결과가 같아야 합니다. 완료된 발행 건은 `event_publication_archive`로 옮겨지고
`template.events.archive.retention`이 지나면 삭제됩니다:

```mermaid
sequenceDiagram
    autonumber
    participant C as 클라이언트
    participant M as member 모듈
    participant R as Event Publication Registry<br/>(event_publication 테이블)
    participant O as order 모듈

    C->>M: POST /api/v1/members/{id}/deactivate
    M->>M: Member.deactivate()
    M->>R: MemberDeactivatedEvent 저장 (같은 트랜잭션)
    M-->>C: 200 OK

    Note over R,O: 커밋 후 — 비동기, 새 트랜잭션
    R->>O: @ApplicationModuleListener MemberEventListener.on(event)
    O->>O: 해당 회원의 PLACED 주문 전체 취소
    O->>R: 발행 기록을 완료로 마킹

    Note over R: 실패한 발행 건은<br/>주기적으로 다시 제출
```

## 새 모듈 추가하기

1. `com.template.<모듈명>` 패키지 생성
2. 모듈 루트에는 공개 계약만 배치: 파사드 인터페이스, 공개 DTO, 이벤트
3. 구현은 `application` / `domain` / `presentation` 하위 패키지에 배치
4. 모듈의 테이블은 `db/migration/<모듈명>/V1__*.sql`에 추가 — 모듈 전용 폴더이며 `V1`부터 시작
5. 다른 모듈 접근은 파사드 호출 또는 이벤트 수신으로만 — 순환 의존 금지
6. `@ApplicationModuleTest` 모듈 테스트 작성 (의존 모듈 파사드는 `@MockitoBean`으로 대체)
7. `./gradlew test --tests "com.template.ModularityTests"` 로 경계 검증

## 테스트

```bash
./gradlew test                 # 전체 테스트 (Testcontainers가 PostgreSQL 기동)
./gradlew ktlintCheck detekt   # 린트 & 정적 분석
./gradlew ktlintFormat         # 자동 포맷
```

- `ModularityTests` — 모듈 경계를 검증하고 아키텍처 문서(C4/PlantUML + 모듈
  캔버스)를 `build/spring-modulith-docs/`에 생성
- `MemberModuleTests` / `OrderModuleTests` — `Scenario` DSL로 이벤트 발행·소비를
  검증하는 모듈 단위 테스트. 자기 모듈과 `shared`의 마이그레이션만 실행
- 모든 테이블은 테스트마다 실행 전에 비워집니다(`DatabaseCleanupListener`, 모든 Spring
  테스트에 자동 등록). 테스트가 서로의 데이터에 기대지 않습니다

## 설정 프로파일

| 프로파일 | 데이터베이스 | DDL | 비고 |
|---|---|---|---|
| default (local) | docker compose 자동 기동 | `validate` | Swagger UI, SQL 로깅, 사람이 읽는 로그 형식 |
| `prod` | `DB_URL` / `DB_USERNAME` / `DB_PASSWORD` 환경변수 | `validate` | Swagger UI와 API 문서 비활성화, 한 줄 JSON(ECS) 로그 |

### 스키마

스키마는 Flyway가 관리하며 모듈별로 나뉩니다(`spring.modulith.runtime.flyway-enabled`).

```
src/main/resources/db/migration
├── shared/V1__event_publication_registry.sql   # 이력: flyway_schema_history_shared
├── member/V1__members.sql                      # 이력: flyway_schema_history_member
└── order/V1__orders.sql                        # 이력: flyway_schema_history_order
```

모듈마다 마이그레이션 버전을 따로 매기고(폴더마다 `V1`부터 시작) 다른 모듈의 테이블을
참조하지 않습니다. 그래서 모듈 사이에는 외래 키가 없습니다. 엔티티를 바꾸면 해당 모듈
폴더에 새 `V{n}__*.sql`을 함께 추가하고, Hibernate는 모든 프로파일과 Testcontainers
테스트에서 둘이 일치하는지만 검증합니다. 새 데이터베이스에서도 수동 작업 없이 기동됩니다.

### 관측성

모든 로그에는 요청 ID(`X-Request-Id`, 클라이언트가 보내지 않으면 새로 발급)와
OpenTelemetry 추적 ID가 찍히고, 두 값 모두 비동기 이벤트 리스너까지 이어집니다.
W3C `traceparent` 헤더가 들어오면 그 추적을 이어받습니다.

수집기를 설정하기 전에는 아무것도 전송하지 않으므로 수집기 없이도 실행됩니다. 전송하려면
표준 OpenTelemetry 환경 변수(예: `OTEL_EXPORTER_OTLP_ENDPOINT=http://collector:4318`)를
지정하고, 지표 전송은 `MANAGEMENT_OTLP_METRICS_EXPORT_ENABLED=true`로 켭니다.

## 기여하기

기여를 환영합니다! 버그 리포트, 기능 제안, PR 모두 이 템플릿을 더 좋게
만드는 데 도움이 됩니다.

1. **Fork** 후 `develop`에서 브랜치를 생성합니다

   ```bash
   git checkout -b feat/amazing-feature
   ```

2. **변경 작업** — 모듈 경계 규칙을 지켜주세요
   (전체 컨벤션은 [AGENTS.md](AGENTS.md) 참고)

3. PR을 열기 전에 **검증**이 통과하는지 확인합니다

   ```bash
   ./gradlew clean build   # 테스트 + ktlint + detekt + 모듈 경계 검증
   ```

4. [Conventional Commits](https://www.conventionalcommits.org) 형식으로 **커밋**합니다

   ```
   feat: add payment module
   fix: handle duplicate email on registration
   docs: clarify event direction rule
   ```

5. 무엇을, 왜 변경했는지 명확히 적어 **Pull Request**를 엽니다

규모가 있는 변경이라면 시간을 들이기 전에 먼저 이슈를 열어 방향을
논의해주세요.

## 라이선스

이 프로젝트는 [MIT License](LICENSE)로 배포됩니다.

## 참고 자료

- [Spring Modulith 공식 레퍼런스](https://docs.spring.io/spring-modulith/reference/)
- [카카오뱅크 — 레거시에서 모듈러 모놀리스로](https://tech.kakaobank.com/posts/2507-legacy-to-modular-monolith-with-spring-modulith/)
- [team-dodn/spring-boot-kotlin-template](https://github.com/team-dodn/spring-boot-kotlin-template)
