# README artwork

## Module house

- File: [module-house.webp](module-house.webp)
- Original illustration generated with the built-in `image_gen` tool.
- Dimensions: 1672 × 941. WebP quality 92; no resizing or compositing.
- The illustration shows one application containing `order`, `member` and `shared`.
- The solid arrow is a synchronous `order → member` facade call.
- The dotted arrow is a runtime asynchronous `member → order` event, not a reverse compile-time dependency.
- PostgreSQL is outside the application image. The Docker plinth packages only the application.
- Technology logos remain separate SVG files below the illustration. They are not generated or given 3D effects.
- Both README languages share the image and retain their Mermaid diagrams.

## Social preview

- File: [social-preview.jpg](social-preview.jpg), 1774 × 887 (2:1), 199,103 bytes (below 1 MB).
- Generated with the built-in `image_gen` tool using the existing module house as a visual reference. JPEG encoding only; no cropping or resizing.
- Exact prompt and generation metadata: [social-preview.prompt.json](social-preview.prompt.json).
- The title card simplifies the house to one application with three modules and a separate database. It is a sharing illustration; the detailed module communication diagram above remains the architecture reference.
- Both README languages link to the same thumbnail in a collapsible section.
- GitHub Social preview is a separate repository setting: Settings → General → Social preview → Edit → Upload an image. Committing this file alone does not configure the setting.
- The upstream repository setting was uploaded and visually verified on January 2, 2027. Forks and repositories generated from this template need their own Social preview setting.
- Validation: check the 2:1 dimensions, file size, image decoding, README paths and visible title before upload. No application code or dependency changes are needed for this artwork.

## Technology logo sources

The following files are unchanged vendor SVGs, used to identify technologies in
this template. Trademarks and logo rights belong to their respective owners;
their usage policies apply separately from this repository's MIT-licensed code.

| File | Official source | Original archive entry |
|---|---|---|
| [kotlin-light.svg](logos/kotlin-light.svg) | [Kotlin brand package](https://resources.jetbrains.com/storage/products/kotlin/docs/kotlin_logos.zip) | `Kotlin Ecosystem Logos/Kotlin/Primary/Dark/Kotlin Logo.svg` (black text) |
| [kotlin-dark.svg](logos/kotlin-dark.svg) | [Kotlin brand package](https://resources.jetbrains.com/storage/products/kotlin/docs/kotlin_logos.zip) | `Kotlin Ecosystem Logos/Kotlin/Primary/Light/Kotlin Logo.svg` (white text) |
| [spring.svg](logos/spring.svg) | [Spring icon](https://spring.io/img/spring.svg) | Direct SVG |
| [postgresql.svg](logos/postgresql.svg) | [PostgreSQL logo](https://wiki.postgresql.org/images/a/a4/PostgreSQL_logo.3colors.svg) | Direct SVG |
| [docker-light.svg](logos/docker-light.svg) | [Docker logo package](https://www.docker.com/static/docker-logos-26.zip) | `logo-ether.svg` |
| [docker-dark.svg](logos/docker-dark.svg) | [Docker logo package](https://www.docker.com/static/docker-logos-26.zip) | `logo-zero.svg` |

Source pages: [Kotlin](https://kotlinlang.org/docs/kotlin-brand-assets.html),
[Spring](https://enterprise.spring.io/trademarks/),
[PostgreSQL](https://wiki.postgresql.org/wiki/Logo),
[Docker](https://www.docker.com/company/newsroom/media-resources/).

The `-light` and `-dark` filenames describe the README background, not the
vendor's archive directory naming. Picture sources choose the appropriate
wordmark without changing the official colors, proportions or SVG content.

## Generation prompt

```text
Use case: infographic-diagram.
Asset type: a polished wide 16:9 GitHub README hero illustration for a Kotlin Spring Modulith template, meant to explain architecture to a first-time developer.
Primary request: a cute, refined, three-dimensional isometric "module house", made of soft clay-like rounded blocks, with technically correct boundaries. Friendly pastel lavender, mint green, warm peach and pale blue on a quiet warm-white studio background. Crisp readable labels, generous negative space, soft contact shadows, restrained detail, premium miniature product-render finish.
Composition: ONE contiguous open-top ivory application house/platform, viewed from above at a gentle isometric angle. Its front plaque says exactly "Spring Modulith". Inside this single application are three clearly separate small rounded room blocks: the lavender block on the left says exactly "order"; the mint block on the right says exactly "member"; the low peach block at the front says exactly "shared". These are modules inside one application, not separate deployed services.
Communication: one clean solid indigo arrow goes from the order block TO the member block, with the arrowhead unambiguously at member and a small readable label exactly "call". Above that route, one distinct curved dotted warm-gold arrow returns from member TO order, with the arrowhead unambiguously at order and a small label exactly "event". A tiny envelope on this dotted return route represents asynchronous notification. No other module-to-module arrows. Make the two routes visibly separate and accurate.
Packaging: beneath ONLY the application house is a shallow pale-blue container-shaped plinth, subtly ribbed, with a readable label exactly "Docker image". On the right, OUTSIDE that container plinth and outside the application house, is a separate soft-blue cylindrical database on its own small base, labelled exactly "PostgreSQL". A thin neutral connector links the application boundary to the separate database. The PostgreSQL base must not sit inside the Docker image plinth.
Typography: use high-contrast dark sans-serif labels, large enough to remain legible when the entire banner is displayed at 800px wide. English text only and exactly the eight quoted labels. No headline, no version numbers, no fabricated logo, no brand emblem, no characters, no extra buildings, no clouds, no trees, no watermark. Official unmodified technology SVG logos will be shown separately below this image in the README, so leave logos out of this artwork. Keep the architecture itself central and easy to understand.
```

