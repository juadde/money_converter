/// Currencies the ECB does not publish and that float against the euro:
/// their rates come from their own central bank. The `Scheduled` workflow
/// publishes them in `nbkr.json` next to the copy of the ECB rates
/// (`tool/nbkr_to_json.py`), and the apps add them to the ECB rates.
///
/// Kyrgyzstani som: official rate of the National Bank of the Kyrgyz
/// Republic (NBKR).
const Set<String> nbkrCurrencies = {'KGS'};

/// True when the rate of [currency] comes from the NBKR.
bool isFromNbkr(String currency) => nbkrCurrencies.contains(currency);
