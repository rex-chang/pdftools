# pdfmerge — native macOS PDF merge & invoice tool

Desktop app to merge multiple PDF files and extract price/tax totals from
Chinese electronic invoices. SwiftUI + PDFKit + Vision, targeting arm64 macOS.

## Project

- **Location**: `swift/PDFMerge/` (SwiftPM package, no Xcode project)
- **Stack**: Swift 5.9 / SwiftUI, PDFKit (preview + merge), Vision (OCR
  fallback), CryptoKit (SHA-256 duplicate detection)
- **Entry point**: `Sources/PDFMerge/PDFMergeApp.swift` — `@main` app + `ContentView`
- **Minimum OS**: macOS 13.0
- **Bundle ID**: `com.rexob.pdftools` (ad-hoc signed)
- **Design mockup**: `designs/pdfmerge-ui/` (HTML prototype, not part of the build)

## Commands

Run from `swift/PDFMerge/`:

| Command | Purpose |
|---|---|
| `swift build` | Debug build |
| `swift test` | Run unit + regression tests |
| `./build-app.sh` | Release build + package `build/PDFMerge.app` |
| `./build-app.sh debug` | Package the existing debug build |
| `open build/PDFMerge.app` | Launch the packaged app |

To update the installed app:
`ditto build/PDFMerge.app /Applications/PDFMerge.app` (or remove the old bundle first).

## Architecture

```
PDFMergeApp.swift        @main app, WindowGroup, ContentView, drag-and-drop
AppState.swift           Composition root — owns the three stores

Models/
  FileItem.swift         Queue item + streaming SHA-256 (FileHasher)
  InvoiceData.swift      Invoice result model + CSV row

Stores/                  @MainActor ObservableObjects
  FileQueueStore.swift   Items, selection, reorder, path/content dedup
  MergeStore.swift       Output settings, merge task, progress/alerts
  InvoiceStore.swift     Extraction task, progress, results dialog

Services/
  PDFMerger.swift        PDFKit page count + ordered merge, atomic write
  InvoiceExtractor.swift Text-layer → OCR fallback orchestration
  InvoiceTokenizer.swift PDFKit/Vision tokens → lines (grouped by Y)
  InvoiceParser.swift    Chinese e-invoice heuristics (价税合计/金额/税额)
  InvoiceOCR.swift       Vision OCR, 4x render, dark-page inversion

Views/
  FileQueueView.swift    Left panel: queue + toolbar + duplicate banner
  PreviewPanel.swift     Right panel: real PDFKit preview of selected file
  SettingsBar.swift      Bottom bar: output settings + merge/extract actions
  InvoiceDialog.swift    Results table + CSV export + raw-text debug

Utils/Format.swift       Byte formatting, PDF extension check
Tests/PDFMergeTests/     Unit tests + real-invoice regression suite
```

## Behavior

- **Merge**: requires ≥2 files; inserts pages in queue order. Corrupt or
  password-protected PDFs (empty-password unlock fails) are skipped and
  reported. Writes to a temp file and moves it into place, so a failed merge
  never leaves a half-written output. The success alert offers "在 Finder 中显示".
- **Duplicates**: path duplicates are rejected on add; content duplicates are
  detected via SHA-256 and flagged with a warning banner.
- **Invoice extraction**: reads the PDF text layer first; if 价税合计 is not
  found, falls back to Vision OCR (renders at 4x, inverts mostly-dark pages).
  Results appear in a table with CSV export and an on-demand raw-text view.
- **Concurrency**: stores are `@MainActor`; hashing, merging, and OCR run in
  `Task.detached`. Cancellation is cooperative (`Task.checkCancellation` /
  `Task.isCancelled`). A generation counter prevents a cancelled task's finish
  callback from overwriting a newer run.

## Conventions

- **Language**: all user-facing UI text is Chinese; identifiers and comments
  are English.
- **State**: one store per responsibility. Views observe only the stores they
  need (`@ObservedObject`); `AppState` republishes child changes for the root
  alert/sheet bindings.
- **Errors**: user-facing messages are Chinese strings surfaced via alerts or
  the invoice table's 备注 column; services throw `LocalizedError` types.
- **No Go code**: the original Go/Fyne implementation was removed; the Swift
  package is the only build target.

## Tests

`swift test` runs the unit suite plus a real-invoice regression suite. The
regression tests are skipped unless the local sample folder exists at the path
configured in `InvoiceExtractionRegressionTests.invoiceDir` — financial
documents are not shipped in the repo. Point it at your own samples to enable
full coverage.
