# Code signing policy

Free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

This policy applies to the Windows app of Money Converter published on the [GitHub releases](https://github.com/juadde/money_converter/releases) of this repository.

## What is signed

- `moneyconverter.exe`, the executable of the app, in `money-converter-windows-x64.zip` (GitHub releases) and in the MSIX package. The release notes say whether the zip of a release is signed.
- Only binaries built from this public repository by GitHub Actions, on GitHub-hosted runners, with the [`Pipeline`](.github/workflows/ci.yml) workflow are submitted for signing. SignPath fetches them from the workflow run itself.
- The product name (`Money Converter`) and the version of the executable are checked by SignPath before signing ([artifact configuration](store/signpath/artifact-configuration.xml)).
- Third-party binaries shipped with the app (the Flutter engine `flutter_windows.dll`, plugin DLLs, the Microsoft Visual C++ runtime) are not signed with this certificate.
- The Microsoft Store package is signed by Microsoft.
- Pull requests are never signed.

## Team roles

| Role | Members |
| --- | --- |
| Authors (committers) | [Julien Addé (@juadde)](https://github.com/juadde) |
| Reviewers | [Julien Addé (@juadde)](https://github.com/juadde) |
| Approvers | [Julien Addé (@juadde)](https://github.com/juadde) |

Every change goes through a pull request, reviewed and merged by the owner. Every signing request is approved by hand in SignPath. All members use multi-factor authentication on GitHub and on SignPath.

## Privacy policy

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it, except to download public exchange rates: the reference rates of the European Central Bank (ecb.europa.eu), their backup copy and the rates of the National Bank of the Kyrgyz Republic for the som (juadde.github.io). No personal data is sent. See the [privacy policy](https://juadde.github.io/money_converter/privacy.html).
