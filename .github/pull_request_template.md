## Why

<!-- Describe the problem and link related issues. -->

## Changes

<!-- Describe the behavior and any privacy or permission changes. Use synthetic data for screenshots. -->

## Testing

<!-- For app or model changes, copy the applicable lines below outside this comment.
Choose feature, fix or refactor. For a fix, include both results from the same regression test.

Change: fix
Test: model/example_test.odin - describe the input and expected outcome
Before: command and observed failure on the base revision
After: command and observed result on this revision

For an exception, replace Test with one of these lines and request an independent review.
Exception: existing coverage - identify the test and explain how it covers the change
Exception: no behavior change - explain why observable behavior stays the same
-->

<!-- List local checks and outcomes. Docs-only changes may skip local app checks. CI still runs. -->

## Reviewer checklist

- [ ] Check that the named test runs and would catch the changed behavior. For fixes, compare the before and after results.
- [ ] For an exception, check the reason and cited coverage before approving the latest commit. Rerun Build after approval.
- [ ] Confirm Build ran the release and GUI checks and verification passed. Inspect changes to the checks themselves.
- [ ] Flag changes to clipboard capture, storage, paste behavior or macOS permissions.
