"""Unit tests of the tool/ scripts (run by the CI with
`python3 -m unittest discover -s tool/tests`)."""

import base64
import contextlib
import datetime
import hashlib
import io
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest
import unittest.mock
import urllib.error

TOOL = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOL))

import aur_pkgbuild  # noqa: E402
import choco_package  # noqa: E402
import check_actions  # noqa: E402
import web_finalize  # noqa: E402
import web_smoke  # noqa: E402
import check_outdated  # noqa: E402
import coverage_summary  # noqa: E402
import msstore_listing  # noqa: E402
import msstore_submit  # noqa: E402
import nbkr_to_json  # noqa: E402
import play_release  # noqa: E402
import record_channels  # noqa: E402
import snap_promote  # noqa: E402



class NbkrToJsonTest(unittest.TestCase):
    FIXTURE = TOOL.parent / "test" / "fixtures" / "nbkr-daily-sample.xml"

    def test_parse_xml_reads_the_euro_with_a_comma(self):
        date, value = nbkr_to_json.parse_xml(self.FIXTURE.read_bytes())
        self.assertEqual(date, datetime.date(2026, 11, 14))
        self.assertAlmostEqual(value, 96.6905)

    def test_parse_xml_without_euro_fails(self):
        xml = b'<CurrencyRates Date="14.11.2026"><Currency ISOCode="USD"><Nominal>1</Nominal><Value>87,45</Value></Currency></CurrencyRates>'
        with self.assertRaises(ValueError):
            nbkr_to_json.parse_xml(xml)

    def test_parse_rows_finds_the_header_and_the_dates(self):
        rows = [
            ["Official exchange rates of USD, EUR, RUB, KZT and CNY", "", ""],
            ["", "", ""],
            ["Date", "USD", "EUR"],
            [datetime.date(2026, 11, 13), 87.45, 97.0027],
            ["12.11.2026", "87,4500", "97,4888"],
            ["11.11.2026", 87.45, ""],
            ["", "", ""],
        ]
        self.assertEqual(nbkr_to_json.parse_rows(rows), {
            datetime.date(2026, 11, 13): 97.0027,
            datetime.date(2026, 11, 12): 97.4888,
        })

    def test_parse_sheets_merges_the_years(self):
        footer = [["* - rate will act since indicated dates", ""]]
        sheets = [
            [["date*", "USD"], [datetime.date(2011, 12, 31), 46.48]] + footer,
            [["date*", "USD", "EUR"], [datetime.date(2025, 12, 31), 87.44, 102.6]] + footer,
            [["date*", "USD", "EUR"], [datetime.date(2026, 1, 1), 87.44, 102.5188]] + footer,
        ]
        self.assertEqual(nbkr_to_json.parse_sheets(sheets), {
            datetime.date(2025, 12, 31): 102.6,
            datetime.date(2026, 1, 1): 102.5188,
        })
        with self.assertRaises(ValueError):
            nbkr_to_json.parse_sheets([sheets[0]])

    def test_parse_rows_without_euro_fails(self):
        with self.assertRaises(ValueError):
            nbkr_to_json.parse_rows([["Date", "USD"], ["13.11.2026", 87.45]])

    def test_document_keeps_the_last_days_newest_first(self):
        newest = datetime.date(2026, 11, 14)
        rates = {newest - datetime.timedelta(days=d): 90.0 + d for d in range(200)}
        days = nbkr_to_json.document(rates)["days"]
        self.assertEqual(len(days), nbkr_to_json.MAX_DAYS + 1)
        self.assertEqual(days[0], {"date": "2026-11-14", "rates": {"KGS": 90.0}})
        self.assertEqual(days[-1]["date"], "2026-08-06")

    def run_tool(self, *arguments):
        return subprocess.run(
            [sys.executable, str(TOOL / "nbkr_to_json.py"), *arguments],
            check=True, capture_output=True, text=True,
        )

    def test_command_line_with_the_current_table_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            output = pathlib.Path(tmp) / "nbkr.json"
            self.run_tool("--no-xls", "--xml", str(self.FIXTURE), "--output", str(output))
            self.assertEqual(json.loads(output.read_text()), {
                "source": "NBKR",
                "days": [{"date": "2026-11-14", "rates": {"KGS": 96.6905}}],
            })

    def test_command_line_writes_nothing_without_any_rate(self):
        with tempfile.TemporaryDirectory() as tmp:
            output = pathlib.Path(tmp) / "nbkr.json"
            missing = str(pathlib.Path(tmp) / "missing")
            result = self.run_tool("--xls", missing, "--xml", missing, "--output", str(output))
            self.assertFalse(output.exists())
            self.assertIn("::warning::", result.stdout)


class MsstoreSubmitTest(unittest.TestCase):
    def test_manual_draft_message(self):
        text = msstore_submit.manual_draft_message("9ABC", "115")
        self.assertIn("https://partner.microsoft.com/dashboard/products/9ABC/submissions/115", text)
        self.assertIn("windows", text)

    def test_replaces_draft(self):
        self.assertTrue(msstore_submit.replaces_draft("PendingCommit", True))
        self.assertFalse(msstore_submit.replaces_draft("PendingCommit", False))
        self.assertFalse(msstore_submit.replaces_draft("Certification", True))
        self.assertFalse(msstore_submit.replaces_draft(None, True))

    def test_decide(self):
        self.assertFalse(msstore_submit.decide(None)[0])
        for status in ("Certification", "PendingCommit", "CertificationFailed", "Weird"):
            self.assertTrue(msstore_submit.decide(status)[0], status)

    def test_flight_replaces_the_package(self):
        package = pathlib.Path("app.msix")
        submission = {"flightPackages": [{"fileName": "old.msix", "fileStatus": "Uploaded"}]}
        files = msstore_submit.fill_flight(submission, package)
        self.assertEqual(files, {"app.msix": package})
        self.assertEqual([p["fileStatus"] for p in submission["flightPackages"]],
                         ["PendingDelete", "PendingUpload"])

    def test_production_submission_has_every_listing_and_image(self):
        with tempfile.TemporaryDirectory() as tmp:
            listing = pathlib.Path(tmp)
            for locale in msstore_listing.LOCALES.values():
                (listing / locale).mkdir()
                for name in msstore_listing.SCREENSHOTS:
                    (listing / locale / f"{name}.png").write_bytes(b"png")
            for logo in msstore_listing.LOGOS:
                (listing / logo).write_bytes(b"png")
            package = listing / "app.msix"
            package.write_bytes(b"msix")
            submission = {
                "applicationPackages": [{"fileName": "old.msix", "fileStatus": "Uploaded"}],
                "listings": {"en-us": {"baseListing": {
                    "title": "Kept", "images": [{"id": "1", "fileName": "a.png"}]}}},
            }
            files = msstore_submit.fill(submission, listing, package)
        self.assertEqual(len(submission["listings"]), len(msstore_listing.LOCALES))
        english = submission["listings"]["en-us"]["baseListing"]
        self.assertEqual(english["title"], "Kept")
        self.assertEqual(english["images"][0]["fileStatus"], "PendingDelete")
        self.assertTrue(english["releaseNotes"])
        expected = 1 + len(msstore_listing.LOCALES) * len(msstore_listing.SCREENSHOTS) \
            + len(msstore_listing.LOGOS)
        self.assertEqual(len(files), expected)



class RolloutTest(unittest.TestCase):
    SUBMISSION = {"applicationPackages": [
        {"version": "2.1.120.0", "fileStatus": "Uploaded"},
        {"version": "2.1.110.0", "fileStatus": "PendingDelete"}]}
    IN_PROGRESS = {"isPackageRollout": True, "packageRolloutPercentage": 50.0,
                   "packageRolloutStatus": "PackageRolloutInProgress"}

    def test_builds_of_a_submission(self):
        self.assertEqual(msstore_submit.package_builds(self.SUBMISSION), {120})

    def test_prod_finalizes_the_preprod_of_the_same_build(self):
        self.assertEqual(msstore_submit.rollout_action(self.IN_PROGRESS, {120}, 120), ("finalize", None))

    def test_prod_of_another_build_waits(self):
        action, reason = msstore_submit.rollout_action(self.IN_PROGRESS, {120}, 125)
        self.assertEqual(action, "skip")
        self.assertIn("build 120", reason)

    def test_no_rollout_in_progress_submits(self):
        for rollout in (None, {}, dict(self.IN_PROGRESS, packageRolloutStatus="PackageRolloutComplete")):
            self.assertEqual(msstore_submit.rollout_action(rollout, {120}, 125), ("submit", None))

    def test_set_rollout(self):
        submission = {}
        msstore_submit.set_rollout(submission, 50)
        self.assertEqual(submission["packageDeliveryOptions"]["packageRollout"],
                         {"isPackageRollout": True, "packageRolloutPercentage": 50.0})
        msstore_submit.set_rollout(submission, None)
        self.assertFalse(submission["packageDeliveryOptions"]["packageRollout"]["isPackageRollout"])


class FlightNameTest(unittest.TestCase):
    FLIGHTS = [{"flightId": "7bb7b1c8-4c2b-4f6e-9a4e-0d3f7a1b2c3d", "friendlyName": "Tests fermés"}]

    def test_by_name_or_id(self):
        self.assertEqual(msstore_submit.match_flight(self.FLIGHTS, " tests FERMÉS "), self.FLIGHTS[0]["flightId"])
        guid = "00000000-1111-2222-3333-444444444444"
        self.assertEqual(msstore_submit.match_flight([], guid), guid)

    def test_unknown_name(self):
        with self.assertRaises(SystemExit) as error:
            msstore_submit.match_flight(self.FLIGHTS, "Beta")
        self.assertIn('"Tests fermés"', str(error.exception))

class PlayReleaseTest(unittest.TestCase):
    def test_jwt_is_signed_with_the_service_account_key(self):
        with tempfile.TemporaryDirectory() as tmp:
            key = pathlib.Path(tmp) / "key.pem"
            public = pathlib.Path(tmp) / "public.pem"
            subprocess.run(["openssl", "genpkey", "-algorithm", "RSA", "-out", str(key),
                            "-pkeyopt", "rsa_keygen_bits:2048"], check=True, capture_output=True)
            subprocess.run(["openssl", "pkey", "-in", str(key), "-pubout", "-out", str(public)],
                           check=True, capture_output=True)
            account = {"client_email": "ci@example.iam.gserviceaccount.com",
                       "private_key": key.read_text()}
            jwt = play_release.signed_jwt(account, now=1000)
            header, claims, signature = jwt.split(".")
            padded = claims + "=" * (-len(claims) % 4)
            data = json.loads(base64.urlsafe_b64decode(padded))
            self.assertEqual(data["iss"], account["client_email"])
            self.assertEqual(data["exp"], 4600)
            sig = pathlib.Path(tmp) / "sig"
            sig.write_bytes(base64.urlsafe_b64decode(signature + "=" * (-len(signature) % 4)))
            check = subprocess.run(
                ["openssl", "dgst", "-sha256", "-verify", str(public), "-signature", str(sig)],
                input=f"{header}.{claims}".encode(), capture_output=True)
            self.assertEqual(check.returncode, 0, check.stdout + check.stderr)

    def test_release_notes_of_every_language(self):
        notes = play_release.release_notes(TOOL.parent / "fastlane/metadata/android")
        self.assertEqual(len(notes), 8)
        self.assertTrue(all(0 < len(n["text"]) <= 500 for n in notes))

    def test_track_body(self):
        body = play_release.track_body("production", 87, [], None)
        self.assertEqual(body["releases"][0],
                         {"versionCodes": ["87"], "releaseNotes": [], "status": "completed"})
        staged = play_release.track_body("production", 87, [], 0.2)["releases"][0]
        self.assertEqual((staged["status"], staged["userFraction"]), ("inProgress", 0.2))

    def test_play_retries(self):
        self.assertTrue(play_release.retryable(503))
        self.assertTrue(play_release.retryable(429))
        self.assertFalse(play_release.retryable(400))
        self.assertFalse(play_release.retryable(403))
        self.assertEqual([play_release.backoff(a) for a in range(4)], [5, 10, 20, 40])

    def test_play_call_tries_again_on_503(self):
        api = play_release.PlayApi.__new__(play_release.PlayApi)
        api.token, api.package = "t", "p"
        busy = urllib.error.HTTPError("u", 503, "busy", {}, io.BytesIO(b"busy"))
        answer = unittest.mock.MagicMock()
        answer.__enter__.return_value.read.return_value = b'{"id": "1"}'
        with unittest.mock.patch("urllib.request.urlopen", side_effect=[busy, answer]), \
                unittest.mock.patch("time.sleep") as sleep, \
                contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(api.call("POST", "/edits"), {"id": "1"})
        sleep.assert_called_once_with(5)

    def test_play_listing(self):
        with tempfile.TemporaryDirectory() as tmp:
            lang = pathlib.Path(tmp) / "fr-FR"
            (lang / "images" / "phoneScreenshots").mkdir(parents=True)
            (lang / "title.txt").write_text("Convertisseur\n", encoding="utf-8")
            (lang / "full_description.txt").write_text("Texte", encoding="utf-8")
            (lang / "images" / "icon.png").write_bytes(b"icon")
            for name in ("2.png", "1.png"):
                (lang / "images" / "phoneScreenshots" / name).write_bytes(name.encode())
            self.assertEqual(play_release.listing_body(lang),
                             {"language": "fr-FR", "title": "Convertisseur",
                              "fullDescription": "Texte"})
            images = play_release.local_images(lang)
            self.assertEqual(sorted(images), ["icon", "phoneScreenshots"])
            self.assertEqual([f.name for f in images["phoneScreenshots"]], ["1.png", "2.png"])
            shots = images["phoneScreenshots"]
            same = [{"sha256": play_release.sha256(f)} for f in shots]
            self.assertFalse(play_release.images_changed(shots, same))
            self.assertTrue(play_release.images_changed(shots, same[::-1]))
            self.assertTrue(play_release.images_changed(shots, same[:1]))
            self.assertIsNone(play_release.listing_body(lang / "images"))

    def test_play_listing_of_the_repository(self):
        metadata = TOOL.parent / "fastlane/metadata/android"
        bodies = [play_release.listing_body(d) for d in sorted(metadata.iterdir()) if d.is_dir()]
        self.assertEqual(len(bodies), 8)
        self.assertTrue(all({"title", "shortDescription", "fullDescription"} <= set(b) for b in bodies))


class SnapPromoteTest(unittest.TestCase):
    LISTING = """Rev.    Uploaded              Arches    Version    Channels
13      2026-12-10T10:00:00Z  amd64     2.0.0+88   latest/edge*
12      2026-12-09T10:00:00Z  amd64     2.0.0+87   -
"""

    def test_finds_the_revision_of_a_version(self):
        self.assertEqual(snap_promote.find_revision(self.LISTING, "2.0.0+87"), 12)
        self.assertIsNone(snap_promote.find_revision(self.LISTING, "2.0.0+1"))
        self.assertIsNone(snap_promote.find_revision(self.LISTING, "2.0.0+87", arch="arm64"))
        self.assertIsNone(snap_promote.find_revision("", "2.0.0+87"))

    MAP = """Rev.    Uploaded              Arches    Version    Channels
20      2026-12-12T10:00:00Z  amd64     2.1.0+125  latest/edge*
18      2026-12-11T10:00:00Z  amd64     2.1.0+120  latest/beta*, latest/edge
15      2026-12-10T10:00:00Z  amd64     2.1.0+110  latest/stable*, latest/candidate*, latest/beta
"""

    def test_current_builds(self):
        self.assertEqual(snap_promote.current_builds(self.MAP),
                         {"edge": 125, "beta": 120, "stable": 110, "candidate": 110})

    def test_cascades_only_down_and_only_newer(self):
        current = snap_promote.current_builds(self.MAP)
        # prod of 122: stable and candidate (110) and beta (120) get it, edge keeps 125.
        self.assertEqual(snap_promote.channels_to_release("stable", 122, current),
                         (["stable", "candidate", "beta"], [("edge", 125)]))
        # preprod of 120: candidate only; beta already holds 120, edge 125.
        self.assertEqual(snap_promote.channels_to_release("candidate", 120, current),
                         (["candidate"], [("beta", 120), ("edge", 125)]))
        # alpha of 126 when edge did not get it: beta and edge.
        self.assertEqual(snap_promote.channels_to_release("beta", 126, current),
                         (["beta", "edge"], []))
        # Rollback of stable to 100: lower channels get it only if they hold no build.
        self.assertEqual(snap_promote.channels_to_release("stable", 100, {"stable": 110}),
                         (["stable", "candidate", "beta", "edge"], []))
        self.assertEqual(snap_promote.build_number("2.1.0+120"), 120)


class RecordChannelsTest(unittest.TestCase):
    def test_adds_each_store_and_level_once(self):
        body = "**Title**\n\n## Downloads\n\nfiles\n"
        body = record_channels.add_entries(body, "alpha", ["play"], "2026-12-10")
        body = record_channels.add_entries(body, "alpha", ["play", "snap"], "2026-12-11")
        body = record_channels.add_entries(body, "prod", ["play"], "2026-12-20")
        self.assertEqual(body.count("Google Play closed testing"), 1)
        self.assertIn("- 2026-12-10 · alpha: Google Play closed testing", body)
        self.assertIn("- 2026-12-11 · alpha: Snap Store beta", body)
        self.assertIn("- 2026-12-20 · prod: Google Play production", body)
        self.assertTrue(body.index("## Downloads") < body.index("## Channels"))

    def test_every_store_names_its_channels(self):
        for store in ("play", "msstore", "snap", "web"):
            for level in record_channels.LEVELS:
                self.assertNotEqual(record_channels.describe(store, level), f"{store} {level}")
        self.assertEqual(record_channels.describe("github", "prod"), "GitHub latest release")
        self.assertEqual(record_channels.describe("web", "prod"), "Web app (root of GitHub Pages)")


class CheckOutdatedTest(unittest.TestCase):
    def run_check(self, packages):
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as file:
            json.dump({"packages": packages}, file)
        self.addCleanup(os.unlink, file.name)
        # The script prints ::error:: workflow commands: kept out of the CI
        # log, where GitHub would show them as errors of the run.
        output = io.StringIO()
        with contextlib.redirect_stdout(output), contextlib.redirect_stderr(output):
            return check_outdated.main(file.name)

    def test_direct_dependency_behind_fails(self):
        self.assertEqual(self.run_check([{
            "package": "a", "kind": "direct", "current": {"version": "1.0.0"},
            "resolvable": {"version": "2.0.0"}, "latest": {"version": "2.0.0"}}]), 1)

    def test_transitive_or_sdk_pinned_only_notices(self):
        self.assertEqual(self.run_check([
            {"package": "t", "kind": "transitive", "current": {"version": "1.0.0"},
             "resolvable": {"version": "1.1.0"}, "latest": {"version": "1.1.0"}},
            {"package": "intl", "kind": "direct", "current": {"version": "0.20.2"},
             "resolvable": {"version": "0.20.2"}, "latest": {"version": "0.21.0"}},
        ]), 0)

    def test_discontinued_fails(self):
        self.assertEqual(self.run_check([{
            "package": "d", "kind": "transitive", "isDiscontinued": True,
            "current": {"version": "1.0.0"}, "resolvable": {"version": "1.0.0"},
            "latest": {"version": "1.0.0"}}]), 1)



class PinnedToolTest(unittest.TestCase):
    def test_newest_version_and_pattern(self):
        listing = "a\trefs/tags/v2.46.0\nb\trefs/tags/v2.46.1^{}\nc\trefs/tags/v2.9.9\nd\trefs/tags/nightly\n"
        self.assertEqual(check_actions.newest_version(listing), (2, 46, 1))
        line = "          go install github.com/goreleaser/nfpm/v2/cmd/nfpm@v2.46.0"
        self.assertEqual(check_actions.GO_INSTALL.findall(line), [("goreleaser/nfpm", "2.46.0")])

    def test_missing_tag_and_major(self):
        listing = "a\trefs/tags/v4.2.0\nb\trefs/tags/v4.1.0^{}\nc\trefs/tags/v3\n"
        self.assertTrue(check_actions.has_tag(listing, "v4.2.0"))
        self.assertTrue(check_actions.has_tag(listing, "v4.1.0"))
        self.assertFalse(check_actions.has_tag(listing, "v4"))
        self.assertFalse(check_actions.has_tag(listing, "v4.2"))
        self.assertEqual(check_actions.newest_major(listing), 4)

    def test_gems_are_pinned_to_a_version(self):
        find = check_actions.GEM_INSTALL.findall
        self.assertEqual(find("run: sudo gem install fastlane -v 2.243.0 --no-document"),
                         [("fastlane", "2.243.0")])
        self.assertEqual(find("run: sudo gem install fastlane --no-document"), [("fastlane", "")])
        listing = "a\trefs/tags/2.242.0\nb\trefs/tags/2.243.0\nc\trefs/tags/fastlane/9.0.0\n"
        self.assertEqual(check_actions.newest_version(listing), (2, 243, 0))

    def test_actions_are_pinned_to_the_commit_of_their_version(self):
        old, tag_object, new = "a" * 40, "b" * 40, "c" * 40
        listing = (f"{old}\trefs/tags/v3.9.0\n"
                   f"{tag_object}\trefs/tags/v4.2.0\n{new}\trefs/tags/v4.2.0^{{}}\n"
                   f"{new}\trefs/tags/v4\n")
        self.assertIsNone(check_actions.problem(listing, new, "v4.2.0"))
        # A moving tag is not compared with the commit.
        self.assertIsNone(check_actions.problem(listing, old, "v4"))
        self.assertIn("not pinned", check_actions.problem(listing, "v4", ""))
        self.assertIn("no version comment", check_actions.problem(listing, new, ""))
        self.assertIn("no such tag", check_actions.problem(listing, new, "v4.3.0"))
        self.assertIn("not the one of v4.2.0", check_actions.problem(listing, old, "v4.2.0"))
        self.assertIn("v4 is available", check_actions.problem(listing, old, "v3.9.0"))

    def test_uses_with_and_without_a_version_comment(self):
        text = (f"      - uses: owner/repo/path@{'a' * 40} # v1.2.3\n"
                "        uses: owner/other@v2\n      - uses: ./.github/actions/setup\n")
        self.assertEqual(check_actions.USES.findall(text),
                         [("owner/repo", "a" * 40, "v1.2.3"), ("owner/other", "v2", "")])


class WebBuildTest(unittest.TestCase):
    LOCAL = '_flutter.buildConfig = {"useLocalCanvasKit":true};'
    FONTS = '[{"family":"Roboto","fonts":[]}]'

    def test_policy_comes_before_everything_it_covers(self):
        html = '<head><meta charset="UTF-8"><script src="a.js"></script></head>'
        result = web_finalize.with_policy(html)
        self.assertLess(result.index("Content-Security-Policy"), result.index("<script"))
        self.assertEqual(web_finalize.with_policy(result), result)
        with self.assertRaises(SystemExit):
            web_finalize.with_policy("<head></head>")

    def test_refuses_a_build_that_needs_google(self):
        web_finalize.check_local(self.LOCAL, self.FONTS)
        with self.assertRaises(SystemExit):
            web_finalize.check_local("_flutter.buildConfig = {};", self.FONTS)
        with self.assertRaises(SystemExit):
            web_finalize.check_local(self.LOCAL, '[{"family":"MaterialIcons","fonts":[]}]')

    def test_smoke_problems(self):
        page = "<head><title>Currency converter</title></head>"
        hello = '[1:INFO:CONSOLE:1] "hello"'
        self.assertEqual(web_smoke.problems(page, hello, "Money Converter"), [])
        # Still the title of index.html, or a page without any: not started.
        for blank in ("<title>Money Converter</title>", "<body></body>"):
            self.assertEqual(len(web_smoke.problems(blank, "", "Money Converter")), 1)
        refused = '[1:INFO:CONSOLE:1] "Refused to connect: Content Security Policy"'
        self.assertEqual(web_smoke.problems(page, refused, "Money Converter"), [refused])
        missing = '[1:ERROR:CONSOLE:1] "Failed to load resource: 404", source: http://x/nbkr.json'
        self.assertEqual(web_smoke.problems(page, missing, "Money Converter"), [])


class AurPkgbuildTest(unittest.TestCase):
    def test_renders_every_placeholder(self):
        with tempfile.TemporaryDirectory() as tmp:
            bundle = pathlib.Path(tmp) / "b.tar.gz"
            bundle.write_bytes(b"bundle")
            out = pathlib.Path(tmp) / "PKGBUILD"
            argv = ["aur_pkgbuild.py", "--bundle", str(bundle), "--version", "2.1.0", "--build", "125",
                    "--tag", "v2.1.0-125", "--commit", "abc123", "--maintainer", "Me <me@example.com>",
                    "--output", str(out)]
            with unittest.mock.patch("sys.argv", argv), contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(aur_pkgbuild.main(), 0)
            text = out.read_text(encoding="utf-8")
        self.assertNotIn("@", text.replace("me@example.com", ""))
        self.assertIn("pkgver=2.1.0\npkgrel=125", text)
        self.assertIn(hashlib.sha256(b"bundle").hexdigest(), text)
        self.assertIn("releases/download/v2.1.0-125/money-converter-linux-x64.tar.gz", text)

    def test_missing_value(self):
        with self.assertRaises(SystemExit):
            aur_pkgbuild.render("@A@ @B@", {"A": 1})


class CoverageSummaryTest(unittest.TestCase):
    LCOV = """SF:lib/a.dart
DA:1,1
LF:4
LH:3
end_of_record
SF:lib/b.dart
LF:6
LH:1
end_of_record
SF:lib/empty.dart
LF:0
LH:0
end_of_record
"""

    def test_summary(self):
        files = coverage_summary.parse(self.LCOV)
        self.assertEqual(files["lib/a.dart"], (4, 3))
        text = coverage_summary.summary(files)
        self.assertIn("40.0 % (4/10 lines)", text)
        rows = [l for l in text.splitlines() if l.startswith("| `")]
        self.assertTrue(rows[0].startswith("| `lib/b.dart`"))
        self.assertIn("| 0/0 | 100 % |", rows[-1])


class ChocoPackageTest(unittest.TestCase):
    def test_package(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp = pathlib.Path(tmp)
            zip_file = tmp / "money-converter-windows-x64.zip"
            zip_file.write_bytes(b"zip")
            out = tmp / "out"
            argv = ["choco_package.py", "--zip", str(zip_file), "--version", "2.2.2", "--build", "153",
                    "--tag", "v2.2.2-153", "--commit", "abc123", "--output", str(out)]
            with unittest.mock.patch("sys.argv", argv), contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(choco_package.main(), 0)
            nuspec = (out / "money-converter.nuspec").read_text(encoding="utf-8")
            self.assertIn("<version>2.2.2.153</version>", nuspec)
            self.assertIn("money_converter@abc123/snap/gui/icon.png", nuspec)
            self.assertNotRegex(nuspec, r"@[A-Z_0-9]+@")
            import xml.dom.minidom
            xml.dom.minidom.parseString(nuspec.encode())
            script = (out / "tools/chocolateyinstall.ps1").read_text(encoding="utf-8")
            self.assertIn("releases/download/v2.2.2-153/money-converter-windows-x64.zip", script)
            self.assertIn(hashlib.sha256(b"zip").hexdigest(), script)
            self.assertTrue((out / "tools/chocolateyuninstall.ps1").is_file())

    def test_version(self):
        self.assertEqual(choco_package.package_version("2.2.2", 153), "2.2.2.153")
        with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
            choco_package.package_version("2.2", 153)


if __name__ == "__main__":
    unittest.main()
