import Testing
@testable import GameCore

@Suite("Wallet")
struct WalletTests {

    @Test("earning adds to the balance")
    func earn() {
        var wallet = Wallet(coins: 100, gems: 5)
        wallet.earn(coins: 50)
        wallet.earn(gems: 3)
        #expect(wallet.coins == 150)
        #expect(wallet.gems == 8)
    }

    @Test("spending within balance succeeds and deducts")
    func spendEnough() {
        var wallet = Wallet(coins: 100, gems: 5)
        #expect(wallet.spend(coins: 60) == true)
        #expect(wallet.coins == 40)
        #expect(wallet.spend(gems: 5) == true)
        #expect(wallet.gems == 0)
    }

    @Test("spending more than the balance fails and leaves it unchanged")
    func spendTooMuch() {
        var wallet = Wallet(coins: 30, gems: 1)
        #expect(wallet.spend(coins: 31) == false)
        #expect(wallet.coins == 30)
        #expect(wallet.spend(gems: 2) == false)
        #expect(wallet.gems == 1)
    }

    @Test("spending the exact balance succeeds")
    func spendExact() {
        var wallet = Wallet(coins: 30, gems: 0)
        #expect(wallet.spend(coins: 30) == true)
        #expect(wallet.coins == 0)
    }
}
