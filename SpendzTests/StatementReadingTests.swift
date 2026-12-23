import Foundation
import Testing
@testable import Spendz

/// Made-up statements in the kinds of layout banks use. No row comes from a real one.
@MainActor
struct StatementReadingTests {
    private let calendar = Calendar.london

    @Test func readsASignedAmountWithHeadings() throws {
        let statement = try read("""
            Number,Date,Account,Amount,Subcategory,Memo
            ,28/02/2026,20-00-00 12345678,-9.99,Direct Debit,"ACME GYM, LEEDS"
            ,27/02/2026,20-00-00 12345678,1500.00,Funds Transfer,WAGES
            ,13/02/2026,20-00-00 12345678,-42.10,Card,CORNER SHOP
            """)
        #expect(statement.doubts.isEmpty)
        #expect(lines(statement) == [
            "2026-02-13 42.1 CORNER SHOP", "2026-02-27 -1500 WAGES", "2026-02-28 9.99 ACME GYM, LEEDS",
        ])
        #expect(statement.transactions.last?.type == .directDebit)
    }

    @Test func readsSeparateColumnsAndIgnoresAccountNumbers() throws {
        let statement = try read("""
            Transaction Date,Transaction Type,Sort Code,Account Number,Transaction Description,Debit Amount,Credit Amount,Balance,
            16/02/2026,DD,'11-22-33,12345678,ACME GYM,9.99,,90.01
            02/02/2026,FPI,'11-22-33,12345678,SAM,,100.00,100.00
            """)
        #expect(statement.doubts.isEmpty)
        #expect(lines(statement) == ["2026-02-02 -100 SAM", "2026-02-16 9.99 ACME GYM"])
        #expect(statement.transactions.last?.type == .directDebit)
    }

    @Test func moneyInIsNotAPaymentWhenNothingWentOut() throws {
        let statement = try read("""
            Date,Description,Paid out,Paid in
            27/02/2026,WAGES,,1000.00
            27/01/2026,WAGES,,1000.00
            """)
        #expect(statement.transactions.map(\.amountOut) == [-1000, -1000])
    }

    @Test func readsThousandsWithNoCurrencySymbol() throws {
        let statement = try read("""
            Date,Description,Paid out,Paid in,Balance
            27/02/2026,LANDLORD,"1,250.00",,"1,750.00"
            13/02/2026,WAGES,,"1,500.00","3,000.00"
            """)
        #expect(lines(statement) == ["2026-02-13 -1500 WAGES", "2026-02-27 1250 LANDLORD"])
    }

    @Test func skipsAccountDetailsAboveTheTable() throws {
        let statement = try read("""
            "Account Name:","Current ****12345"
            "Account Balance:","£1,020.00"

            "Date","Transaction type","Description","Paid out","Paid in","Balance"
            "01 Feb 2026","Direct debit","ACME WATER","£1,030.50","","£20.00"
            "03 Feb 2026","Transfer","SAM","","£1,000.00","£1,020.00"
            """)
        #expect(statement.doubts.isEmpty)
        #expect(lines(statement) == ["2026-02-01 1030.5 ACME WATER", "2026-02-03 -1000 SAM"])
    }

    @Test func readsUSDatesAndHeadings() throws {
        let statement = try read("""
            Details,Posting Date,Description,Amount,Type,Balance,Check or Slip #
            DEBIT,02/27/2026,"ACME POWER 5551234",-85.20,ACH_DEBIT,914.80,,
            CREDIT,02/03/2026,"PAYROLL",1000.00,ACH_CREDIT,1000.00,,
            """, country: .unitedStates)
        #expect(statement.doubts.isEmpty)
        #expect(lines(statement) == ["2026-02-03 -1000 PAYROLL", "2026-02-27 85.2 ACME POWER 5551234"])
    }

    @Test func readsAFileWithNoHeadings() throws {
        let statement = try read("""
            "02/27/2026","-85.20","*","","ACME POWER"
            "02/20/2026","-9.99","*","","ACME FILMS"
            "02/03/2026","1000.00","*","","PAYROLL"
            """)
        #expect(statement.doubts.isEmpty)
        #expect(lines(statement).last == "2026-02-27 85.2 ACME POWER")
    }

    @Test func findsTheBalanceWithoutHeadings() throws {
        // Money out has no minus here, which only the balance shows.
        let statement = try read("""
            13/02/2026,ACME POWER,100.00,900.00
            14/02/2026,ACME FILMS,10.00,890.00
            15/02/2026,ACME GYM,20.00,870.00
            16/02/2026,REFUND,-5.00,875.00
            """)
        #expect(statement.doubts.isEmpty)
        #expect(lines(statement) == [
            "2026-02-13 100 ACME POWER", "2026-02-14 10 ACME FILMS", "2026-02-15 20 ACME GYM", "2026-02-16 -5 REFUND",
        ])
    }

    @Test func readsAGhanaianStatement() throws {
        let statement = try read("""
            ACCOUNT STATEMENT,,,,,
            Currency:,GHS,,,,
            Trans Date,Value Date,Narration,Debit,Credit,Balance
            27-Feb-2026,27-Feb-2026,ACME INTERNET,"GHS 1,250.00",0.00,"GHS 750.00"
            03-Feb-2026,04-Feb-2026,SALARY,0.00,"GHS 2,000.00","GHS 2,000.00"
            """, country: .ghana)
        #expect(statement.doubts.isEmpty)
        #expect(lines(statement) == ["2026-02-03 -2000 SALARY", "2026-02-27 1250 ACME INTERNET"])
    }

    @Test func readsSemicolonsAndCommaDecimals() throws {
        let statement = try read("""
            Datum;Omschrijving;Bedrag
            27.02.2026;ACME POWER;-1.085,20
            13.02.2026;ACME FILMS;-9,99
            """)
        #expect(lines(statement) == ["2026-02-13 9.99 ACME FILMS", "2026-02-27 1085.2 ACME POWER"])
    }

    @Test func readsADebitOrCreditColumn() throws {
        let statement = try read("""
            Date,Payee,Amount,Dr/Cr
            2026-02-27T10:15:00Z,ACME POWER,85.20,DR
            2026-02-03T09:00:00Z,WAGES,1000.00,CR
            """)
        #expect(statement.doubts.isEmpty)
        #expect(lines(statement) == ["2026-02-03 -1000 WAGES", "2026-02-27 85.2 ACME POWER"])
    }

    @Test func leavesOutPaymentsThatFailed() throws {
        let statement = try read("""
            Type,Started Date,Completed Date,Description,Amount,Fee,Currency,State,Balance
            CARD_PAYMENT,2026-02-01 10:15:00,2026-02-02 08:00:00,ACME FILMS,-9.99,0.00,GBP,COMPLETED,90.01
            CARD_PAYMENT,2026-02-03 10:15:00,,ACME SHOP,-20.00,0.00,GBP,DECLINED,
            CARD_PAYMENT,2026-02-04 10:15:00,2026-02-05 08:00:00,ACME GYM,-10.00,0.00,GBP,COMPLETED,80.01
            """)
        #expect(lines(statement) == ["2026-02-01 9.99 ACME FILMS", "2026-02-04 10 ACME GYM"])
    }

    @Test(arguments: [(Country.unitedKingdom, DateOrder.dayFirst), (.unitedStates, .monthFirst)])
    func asksWhenTheDateOrderIsUnclear(country: Country, suggested: DateOrder) throws {
        var statement = try read("""
            Date,Description,Amount
            03/04/2026,ACME POWER,-85.20
            05/04/2026,ACME FILMS,-9.99
            """, country: country)
        #expect(statement.doubts == [.dateOrder])
        #expect(statement.layout.dateOrder == suggested)

        statement.layout.dateOrder = .dayFirst
        #expect(statement.transactions.map { calendar.text($0.date) } == ["2026-04-03", "2026-04-05"])
        statement.layout.dateOrder = .monthFirst
        #expect(statement.transactions.map { calendar.text($0.date) } == ["2026-03-04", "2026-05-04"])
    }

    @Test func asksWhichColumnIsMoneyOut() throws {
        let statement = try read("""
            27/02/2026,ACME POWER,85.20,
            13/02/2026,WAGES,,1000.00
            12/02/2026,ACME FILMS,9.99,
            """)
        #expect(statement.doubts == [.columns])
    }

    @Test func asksWhenMostAmountsHaveNoMinus() throws {
        let statement = try read("""
            Date,Description,Amount
            27/02/2026,ACME POWER,85.20
            13/02/2026,PAYMENT RECEIVED,-100.00
            12/02/2026,ACME FILMS,9.99
            """)
        #expect(statement.doubts == [.moneyOut])
    }

    @Test(arguments: [
        "", "Dear Sam,\nThank you for your letter.", "Name,Colour\nSam,Blue\nAlex,Red",
        "Date,Note\n01/02/2026,Dentist\n02/02/2026,Haircut",
    ])
    func rejectsFilesThatArentStatements(text: String) {
        #expect(throws: StatementProblem.notAStatement) { try read(text) }
    }

    @Test func joinsFilesThatOverlap() throws {
        let january = "Date,Description,Amount\n15/01/2026,ACME GYM,-20\n31/01/2026,CAFE,-4\n31/01/2026,CAFE,-4"
        let february = "Date,Description,Amount\n31/01/2026,CAFE,-4\n15/02/2026,ACME GYM,-20"
        let statement = try StatementFinder.statement(
            in: [.text(february), .text(january)], country: .unitedKingdom, calendar: calendar
        )
        #expect(lines(statement) == [
            "2026-01-15 20 ACME GYM", "2026-01-31 4 CAFE", "2026-02-15 20 ACME GYM",
        ])
    }

    @Test func rejectsFilesFromDifferentAccounts() {
        let one = "Date,Description,Amount\n15/01/2026,ACME GYM,-20\n31/01/2026,CAFE,-4"
        let other = "Date,Amount,Payee\n15/01/2026,-20,ACME GYM\n31/01/2026,-4,CAFE"
        #expect(throws: StatementProblem.differentLayouts) {
            try StatementFinder.statement(
                in: [.text(one), .text(other)], country: .unitedKingdom, calendar: calendar
            )
        }
    }

    @Test func opensTextFilesOnly() {
        #expect(CSVReader.text(from: Data("%PDF-1.7".utf8)) == nil)
        #expect(CSVReader.text(from: Data([0x50, 0x4B, 0x03, 0x04, 0x00, 0x00])) == nil)
        #expect(CSVReader.text(from: Data("\u{FEFF}Date".utf8)) == "Date")
        #expect(CSVReader.text(from: Data([0xA3, 0x39])) == "£9")
    }

    @Test func readsQuotedCells() {
        let text = "a,\"b, \"\"c\"\"\",\"d\ne\"\r\n\r\nf\n"
        #expect(CSVReader.rows(from: text, separator: ",") == [["a", "b, \"c\"", "d\ne"], ["f"]])
    }

    @Test(arguments: [
        ("-£1,200.50", "-1200.5"), ("£-9.99", "-9.99"), ("(9.99)", "-9.99"), ("9.99-", "-9.99"), ("−5", "-5"),
        ("9.99 DR", "-9.99"), ("9.99CR", "9.99"), ("GH₵50.00", "50"), ("USD 1,250", "1250"), (".50", "0.5"),
    ])
    func readsAmounts(text: String, expected: String) {
        #expect(StatementAmount.parse(text, decimalSeparator: ".") == Decimal(string: expected))
    }

    @Test(arguments: ["", "-", "£", "11-22-33", "01.02.2026", "1,2", "ACME 24", "12:30"])
    func rejectsOtherNumbers(text: String) {
        #expect(StatementAmount.parse(text, decimalSeparator: ".") == nil)
    }

    @Test(arguments: [
        ("03/04/2026", "2026-04-03"), ("3-Apr-26", "2026-04-03"), ("Apr 3, 2026", "2026-04-03"),
        ("2026-04-03T10:15:00Z", "2026-04-03"), ("03 April 2026 10:15", "2026-04-03"),
        ("31/02/2026", nil), ("03/04", nil), ("11-22-33 1", nil), ("Payment 3 2026", nil),
        ("1,500.00", nil), ("1.250,00", nil),
    ])
    func readsDates(text: String, expected: String?) {
        let date = StatementDate(text)?.date(order: .dayFirst, calendar: calendar)
        #expect(date.map(calendar.text) == expected)
    }

    private func read(_ text: String, country: Country = .unitedKingdom) throws -> Statement {
        try StatementFinder.statement(in: [.text(text)], country: country, calendar: calendar)
    }

    private func lines(_ statement: Statement) -> [String] {
        statement.transactions.map { "\(calendar.text($0.date)) \($0.amountOut) \($0.description)" }
    }
}
