import XCTest
@testable import PDFMerge

/// Regression tests for the 2026-08 invoice folder.
///
/// Two invoices had the 价税合计 label merged with the 合计 row or split
/// across lines, and the parser used to take 金额 as 价税合计:
///   - 电子发票.pdf: `(小写) ¥` and `282.00` landed on separate lines.
///   - 飞猪…报销凭证.pdf: 合计 + 价税合计 were Y-merged into one line, with
///     the real `¥1037.00` one line below.
///
/// These tests pin both the totals and the 金额/税额 split. The folder is
/// developer-specific; on other machines the suite is skipped.
final class InvoiceExtraction202608RegressionTests: XCTestCase {

    private let invoiceDir = "/Users/admin/NutstoreFiles/我的坚果云/工作/发票/202608"

    /// (filename, 价税合计, 金额, 税额)
    private let expected: [(name: String, total: String, before: String, tax: String)] = [
        ("电子发票.pdf", "282.00", "266.03", "15.97"),
        ("【飞猪】上海-深圳 深圳-河内  订单10097030679539-机票款凭证 报销凭证.pdf",
         "1037.00", "978.30", "58.70"),
    ]

    func testGrandTotalBelowLabel() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: invoiceDir),
                          "Invoice folder not present — skipping 202608 regression suite")
        for e in expected {
            let path = (invoiceDir as NSString).appendingPathComponent(e.name)
            guard FileManager.default.fileExists(atPath: path) else { continue }
            let r = InvoiceExtractor.extract(at: path)
            XCTAssertEqual(r.totalWithTax, e.total, "价税合计 mismatch for \(e.name)")
            XCTAssertEqual(r.totalBefore, e.before, "金额 mismatch for \(e.name)")
            XCTAssertEqual(r.taxAmount, e.tax, "税额 mismatch for \(e.name)")
        }
    }
}
