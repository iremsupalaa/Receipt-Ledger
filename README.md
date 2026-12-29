# Receipt Ledger

An iOS app that reads Turkish receipts and keeps track of your spending. Take a photo of a receipt, check the values, and save. Text recognition and storage both happen on the device, so your receipts are never uploaded.

The interface is in Turkish. "Fiş Defteri" means "receipt ledger".

| Expenses | Read from a receipt | Monthly summary | Dark theme |
| :---: | :---: | :---: | :---: |
| <img src="docs/images/expenses.png" width="200" alt="Expenses grouped by day under this month's total"> | <img src="docs/images/scan.png" width="200" alt="New expense form filled in from a pharmacy receipt"> | <img src="docs/images/summary.png" width="200" alt="Six-month bar chart above a paper receipt with the month's total and categories"> | <img src="docs/images/dark.png" width="200" alt="The list of expenses in the dark theme"> |

The screenshots show sample data.

## Features

- **Receipt scanning:** reads the merchant, date, total, and VAT with the camera or from a photo. A field that can't be read is marked in the form, not guessed.
- **Category suggestions:** uses the category you last saved for the same merchant, or a word in the name. For example, "Eczanesi" (pharmacy) suggests health.
- **Monthly summary:** shows the month's total, the VAT on its receipts, and the share of each category. Tap a bar in the chart to switch months, or a category to see its expenses.
- **Manual entry:** lets you add, edit, and delete expenses without a receipt.
- **Light and dark themes:** follow the iPhone's setting, or choose a theme in the app.

## How a receipt becomes an expense

1. `ReceiptCamera` takes a straightened photo with VisionKit.
2. `ReceiptScanner` finds the text with Vision, in the background.
3. `TextLineMerger` puts pieces that sit side by side back on one line. Vision returns "TOPLAM" and "*435,00" separately.
4. `ReceiptParser` picks out the merchant, date, total, and VAT. It tells the grand total apart from lines such as "ARA TOPLAM" (subtotal) and "TOPLAM KDV" (total VAT).
5. `ExpenseDraft` holds the values while you check them. An `Expense` is stored only when the draft is valid and you save it.

## Built with

- Swift 6 and SwiftUI
- SwiftData for storage
- Vision and VisionKit for scanning
- Swift Charts for the monthly chart
- Swift Testing for unit tests

The app has no third-party dependencies.

## Run the app

You need Xcode 26 or later. The app supports iPhones with iOS 17 or later.

1. Clone the repository and open the project:

   ```bash
   git clone https://github.com/iremsupalaa/receipt-ledger.git
   open receipt-ledger/ReceiptLedger.xcodeproj
   ```

2. Select an iPhone simulator and press **⌘R**.
3. To run the tests, press **⌘U**.

The simulator has no camera. Tap the photo button next to **Fiş okut** to read a receipt from a photo instead.

## Project structure

| Folder | Contents |
| --- | --- |
| `ReceiptLedger/Models` | Stored expenses, the form draft, categories, day and month totals, and the theme setting |
| `ReceiptLedger/Support` | Text recognition, receipt parsing, Turkish amounts, and category suggestions |
| `ReceiptLedger/Views` | SwiftUI screens and the document camera |
| `ReceiptLedgerTests` | Unit tests |

## Known limits

- Accuracy on real, worn, or creased receipts has not been measured yet.
- Some older iOS versions can't recognize Turkish text. The app then reads digits and plain letters, but Turkish letters in merchant names can be wrong.
- Each scan reads one receipt, from the first page only.

## License

[MIT](LICENSE)