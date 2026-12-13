/// Currencies the ECB does not publish and that float against the euro:
/// their rates come from their own central bank. The `Scheduled` workflow
/// adds them to the GitHub copy of the rates (`tool/nbkr_to_json.py`), and
/// the apps that read the ECB directly take them from that copy.
///
/// Kyrgyzstani som: official rate of the National Bank of the Kyrgyz
/// Republic (NBKR).
const Set<String> nbkrCurrencies = {'KGS'};

/// True when the rate of [currency] comes from the NBKR.
bool isFromNbkr(String currency) => nbkrCurrencies.contains(currency);
