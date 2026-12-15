# Contributing

Contributions are welcome: new lab sets, corrections of command output for another product version,
fixes to the console, or a new database stack (see "Adding a new database stack" in the README).

## Licence of contributions

Lab Console is licensed under the [Apache License 2.0](LICENSE). By submitting a contribution you
confirm that

1. you wrote it, or you have the right to submit it under the Apache License 2.0 (section 5 of that
   licence applies to every contribution you intentionally submit);
2. it contains no text, code or output copied from sources whose licence does not allow
   redistribution under Apache-2.0 - in particular **no copied product documentation** and no
   proprietary or licensed material. Lab text must be written in your own words; short command
   names and option names are fine;
3. it contains no secrets, personal data or real hostnames.

Sign off your commits (`git commit -s`) to certify the
[Developer Certificate of Origin 1.1](https://developercertificate.org/).

## Before you open a pull request

* **Run every command of a new or changed lab** against the real container on fresh volumes, in
  order, and note the product version you used.
* Keep labs idempotent where possible and clean up at the end of a lab.
* Do not commit `.env`, volumes, dumps, logs or the `SOURCE/` folder (they are in `.gitignore`).
* Keep `web-app/` free of database-specific code.
* Add or update the stack's `NOTES.md`; if you add a third-party image or tool, add it to `NOTICE`
  and `THIRD-PARTY-NOTICES.md` with its licence.
* Shell scripts and JSON files must use LF line endings (`.gitattributes` enforces this).

## Conduct

Be respectful. See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
