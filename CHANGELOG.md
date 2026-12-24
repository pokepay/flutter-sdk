## 2.4.0
* **Added `VeritransRequestError`**, thrown by `VeritransAPI.getVeritransToken` when Veritrans rejects a card, with the same `status`, `code` and `message` on iOS and Android. Previously iOS dropped these fields and Android buried them in a `ProcessingError` message. It extends `ProcessingError`, so an existing `on ProcessingError` still catches it; to handle rejected cards separately, catch `VeritransRequestError` first
* On Android, the `message` of that error no longer contains the raw error JSON and stack trace. An app that parsed `code` out of that string must use `VeritransRequestError.code` instead

## 2.3.1
* Fixed a `type 'String' is not a subtype of type 'Cashtray' in type cast` error when calling `toJson` on the `TokenInfo` that `getTokenInfo` returns for a cashtray QR. `getTokenInfo` returns an empty token for a cashtray, because the user who scanned it cannot read the cashtray itself, and `fromJson`/`toJson` now pass that token through instead of casting it

## 2.3.0
* Bumped the iOS `Pokepay` dependency to 2.3.0
* **Raised the minimum iOS deployment target to 15.0.** Apps embedding this plugin must set `platform :ios, '15.0'` in their `ios/Podfile`, add a `post_install` hook raising `IPHONEOS_DEPLOYMENT_TARGET` for all pods, and match it on the `Runner` target -- see the iOS setup section in the README. The hook is required because `APIKit` declares iOS 9.0 and the `Flutter` pod declares 11.0, which Xcode 26 and later refuse to build
* Removed `import Result` from the iOS plugin: `Pokepay` 2.3.0 dropped the `antitypical/Result` dependency, which had been a no-op shim over the standard library's `Result` since Swift 5. No Dart-facing API changed

## 2.2.2
* Fixed a NullPointerException on Android when `requestId` was omitted (null) on `createTransactionWithBill`/`WithCashtray`/`WithCheck`/`WithCpm` and `createTransactionWithJwt` -- a null `requestId` is now passed through to the native SDK instead of being parsed as a UUID
* Added validation for `requestId`: it must be a lowercase RFC 4122 UUID in the 8-4-4-4-12 hexadecimal form, and a malformed value now throws a `ProcessingError` on both platforms. Previously iOS silently dropped a malformed `request_id`, creating a non-idempotent transaction that could double-charge on retry
* Bumped the iOS `Pokepay` dependency to 2.2.1

## 2.2.1
* Fixed a FormatException when parsing dates on iOS devices set to 12-hour time (the date formatter now uses the `en_US_POSIX` locale)

## 2.2.0
* Synced with Native SDKs version 2.2.0 (iOS `Pokepay` 2.2.0, Android `pokepaylib` 2.2.0)
* Regenerated the auto-generated Bank API from `bank.yaml`
* Added auto-generated Terminal, Transaction (get/refund), Check, Account, and User endpoints
* Renamed generated transaction methods to `createTransactionWithCashtray`/`WithBill`/`WithCheck`

## 2.1.1
* Fixed parsing wrong JSON keys for PrivateMoney and BankPayRedirectUrl

## 2.1.0
* Fixed amount type conversion for Create Bill/Cpm Transactions
* Align with iOS SDK version 2.1.0

## 2.0.28
* Create Bill/Cashtray/Check/Cpm with Fallback
* Get User Tag Subgroups
* Fixed IdentifyIndividual on iOS

## 2.0.27
* Added individual identification number
* Sync with Native SDKs version 2.0.27

## 2.0.25
* Added topupMethods field on privateMoney when retrieved by getAccount (account.privateMoney.topupMethods).
* The type for topupMethods can be "credit-card", "sevenbank-atm", "paytree-bank", or "cvs".

## 2.0.24
* Added exchangeDelegationCode and exchangeToken

## 2.0.23
* Added Seven ATM Session related APIs to support Seven Bank feature
* Added topupQuotaId on check, cashtray, cpm, JWT transactions and Bankpay Topup to support lottery feature
* Added CVS related APIs to support convenience store feature
* Added Jihanpi related APIs to support Jihanpi feature

## 2.0.22
* Added test environments (topic1, topic2, topic3, loadtest)

## 2.0.21
* Fix `AccountTopupStats` response

## 2.0.20
* Fix CreditCard endpoints for iOS and Android

## 2.0.19
* Add `GetAccountTopupStats` and `GetTransactionByRequestId`

## 2.0.17
* Added `requestId` to `topupWithCreditCardMdkToken` and `TopupWithCreditCardMembership` endpoints

## 2.0.16
* Added `GetVeritransToken` endpoint
* Added CreditCard endpoints (create, get, delete, topup)

## 2.0.14
* Fix `createAccountCPMToken` API to handle multiple key values in metadata

## 2.0.13
* Fix `deleteBankPay` API

## 2.0.12
* Added optional `requestId` to `bankPayTopUp` API

## 2.0.11
**Sync with Native SDK versions**
* Added `deleteBankPay` API for BankPay

## 2.0.9
* Added `kana` to request params and `paytreeCustomerNumber ` to response from CreateBankPay API

## 2.0.8
* Added `can_use_c2c_transfer` to `GetPrivateMoney` and `SearchPrivateMoney` API responses
* Added `GetAccountCampaignPointAmounts` API

## 2.0.7
* Fixed `getBankPay`, `createBankPay` response from API

## 2.0.6
* Added `identifyIndividual` API for My Number
* Added `createBankPay`, `getBankPay`, `bankpayTopup` APIs for BankPay

## 2.0.5
* Added `additionalPrivateMoneys` field on `Bill` response

## 2.0.4
**Sync with Native SDK versions**
* Added custom fallback for scanning token
* Added `RequestId` parameter for create transactions with `Bill`, `Cashtray`, `Check`, and `CPM`
* Added `pointDept` parameter for `Account` response

## 1.0.6
* Upgrade to flutter 3.0
* Null safety
* Make the transaction can choose to use points or not.
* Support custom domain.

## 1.0.4
* Modified API

## 1.0.3
* Add Coupon feature.

## 1.0.1
* Add Readme let user more know how to use SDK.

## 1.0.0
* First version