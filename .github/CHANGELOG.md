# Changelog

## [2.0.1](https://github.com/cycneuramus/nmgr/compare/v2.0.0...v2.0.1) (2026-12-08)


### Bug Fixes

* Pick correct allocation in multi-group jobs for logs/exec/shell actions ([790db77](https://github.com/cycneuramus/nmgr/commit/790db7718fea69429d2ae50ebc78c007ecad659b))

## [2.0.0](https://github.com/cycneuramus/nmgr/compare/v1.2.7...v2.0.0) (2026-12-08)


### ⚠ BREAKING CHANGES

* Simplify CLI and completion
* Use only Nomad CLI transport

### Features

* Expose --list-{actions,targets} flags ([2763694](https://github.com/cycneuramus/nmgr/commit/276369447234e4ffcb105d857b22ca35a2570d3e))


### Bug Fixes

* Broaden definition of running job to include e.g. 'pending' statuses ([7f64459](https://github.com/cycneuramus/nmgr/commit/7f64459ea55d3648d5ca8c8e7740db3af71a0ece))
* Completion offers only running jobs for image and reconcile actions ([b8b6d0f](https://github.com/cycneuramus/nmgr/commit/b8b6d0fcf4e8def3611364e40152a56cc83290a2))
* Don't match jobs on empty filter pattern ([a8a3a9e](https://github.com/cycneuramus/nmgr/commit/a8a3a9eacbe07cc875879e61cc075d3f4c3677b0))
* Edit action respects --dry-run ([ea4d55a](https://github.com/cycneuramus/nmgr/commit/ea4d55a82baa2e82e354eb517520c703a62a7079))
* Expand home dir tilde for config path ([67336f0](https://github.com/cycneuramus/nmgr/commit/67336f0bcad1def75cbc0756bc8bf25b5234c712))
* Get Nomad job names by 'ID' field instead of 'Name' (which defaults to ID but can be overridden) ([3492ee5](https://github.com/cycneuramus/nmgr/commit/3492ee5e383435a8f273b0a3c7c251319672b1ea))


### Code Refactoring

* Simplify CLI and completion ([90840df](https://github.com/cycneuramus/nmgr/commit/90840df7c279adc79e0c7aea98d4d0cd025d95a0))
* Use only Nomad CLI transport ([4a205c5](https://github.com/cycneuramus/nmgr/commit/4a205c58e5ccad57032c27f5a251ae657d81f8db))

## [1.2.7](https://github.com/cycneuramus/nmgr/compare/v1.2.6...v1.2.7) (2026-11-13)


### Bug Fixes

* Don't skip running jobs in up action ([c146258](https://github.com/cycneuramus/nmgr/commit/c146258564372cd2e9832f1ff387343ab9433a71))

## [1.2.6](https://github.com/cycneuramus/nmgr/compare/v1.2.5...v1.2.6) (2026-11-09)


### Bug Fixes

* Broaden error catching on config load ([7e04db8](https://github.com/cycneuramus/nmgr/commit/7e04db80d24afe7680f6a3bf1552270d730d5d03))
* Don't reject $EDITOR with arguments ([4095231](https://github.com/cycneuramus/nmgr/commit/40952313c9b171757169bc1f25bbea18c6556b29))
* Return API response body ([ce4e29f](https://github.com/cycneuramus/nmgr/commit/ce4e29f85da197aeaade15e0322b7ac1b03dd999))

## [1.2.5](https://github.com/cycneuramus/nmgr/compare/v1.2.4...v1.2.5) (2026-11-07)


### Bug Fixes

* Actually abort edit action on invalid editor ([1b8e447](https://github.com/cycneuramus/nmgr/commit/1b8e4477f8ed3f67f8b25c4531041a1328dbdc6d))
* Actually skip running jobs instead of relying on 'nomad run' idempotency ([7cc86d9](https://github.com/cycneuramus/nmgr/commit/7cc86d9e913d9cb212124a83325f326aa76eece1))
* Avoid crashing single-job actions on empty target ([0e9010c](https://github.com/cycneuramus/nmgr/commit/0e9010c28ed7a84b289b945cedcabee014c04d16))
* Avoid empty strings in config parsing leading to false-positives ([0fbc84b](https://github.com/cycneuramus/nmgr/commit/0fbc84b79331e38597fe64a1c481216dd41dd20a))
* Don't return HTTP response whatever the status code ([97460f4](https://github.com/cycneuramus/nmgr/commit/97460f4206e6607cdba6dee6b6ea43b48416e353))
* Properly close editor process ([0f0066a](https://github.com/cycneuramus/nmgr/commit/0f0066a7d2373bae230873d80efdc0fdb91142e9))
* Properly close nomad process ([65ade7a](https://github.com/cycneuramus/nmgr/commit/65ade7a111a020430724bf17923b77f6b1c3396c))


### Performance Improvements

* Avoid unneeded API calls on reconcile ([bc2786c](https://github.com/cycneuramus/nmgr/commit/bc2786c695bbe1afeb1dceb466a081d7d0ee8045))

## [1.2.4](https://github.com/cycneuramus/nmgr/compare/v1.2.3...v1.2.4) (2026-03-30)


### Bug Fixes

* Don't break target groups by pre-filtering on job running state ([36fbf57](https://github.com/cycneuramus/nmgr/commit/36fbf576659e2c9249ab97dbff55859417cc890e))

## [1.2.3](https://github.com/cycneuramus/nmgr/compare/v1.2.2...v1.2.3) (2026-02-26)


### Bug Fixes

* Prevent reconcile false-positives due to unsorted image seqs ([7396090](https://github.com/cycneuramus/nmgr/commit/739609088d41883aaa7144bc09acf431b922a76d))

## [1.2.2](https://github.com/cycneuramus/nmgr/compare/v1.2.1...v1.2.2) (2026-02-26)


### Bug Fixes

* Add HTTP client timeout ([ce88566](https://github.com/cycneuramus/nmgr/commit/ce88566a265fa049878343c6ef38cd483ac14776))
* Raise error with HCL spec path, not content ([d79e151](https://github.com/cycneuramus/nmgr/commit/d79e1511e780c4208685ff0e16dd3db663bbb13e))
* Validate EDITOR env var and avoid shell execution ([aff630f](https://github.com/cycneuramus/nmgr/commit/aff630f35fd963be1186eedde25c26636eef89cb))


### Performance Improvements

* Compute config paths on-demand, not during job discovery ([763e2a3](https://github.com/cycneuramus/nmgr/commit/763e2a313f9ceaaa1780c95e03e04031f4c8a6f6))

## [1.2.1](https://github.com/cycneuramus/nmgr/compare/v1.2.0...v1.2.1) (2026-02-26)


### Bug Fixes

* Don't duplicate live images in output for jobs using same image in multiple tasks ([264fce1](https://github.com/cycneuramus/nmgr/commit/264fce19159613f23a112e39289bfdb653b208c3))
* Handle jobs of non-service type lacking container images ([fbf55eb](https://github.com/cycneuramus/nmgr/commit/fbf55eb0d94a1c073a796f86a7504ce49e99b8d8))


### Performance Improvements

* Replace redundant API calls with improved state storage ([7d1cca7](https://github.com/cycneuramus/nmgr/commit/7d1cca7c245a080ecfdb33b80b553461dad33a53))
* Use streaming iterator on filter matching instead of reading entire files ([73f925c](https://github.com/cycneuramus/nmgr/commit/73f925c5ee442bfa685cdb22518ce8b79a6da0dc))

## [1.2.0](https://github.com/cycneuramus/nmgr/compare/v1.1.0...v1.2.0) (2026-02-22)


### Features

* Add 'shell' action ([e266589](https://github.com/cycneuramus/nmgr/commit/e2665896f5bea43c9accabc910b605b1171b4301))
* Support multiple target jobs ([4ade629](https://github.com/cycneuramus/nmgr/commit/4ade629fbee1fb382e797884d0f26997ff81ef8d))


### Bug Fixes

* Use allocID instead of job name in exec-like actions to handle jobs with multiple allocations ([de2d363](https://github.com/cycneuramus/nmgr/commit/de2d3630d8a261e8456876ef793be32bd89651a1))

## [1.1.0](https://github.com/cycneuramus/nmgr/compare/v1.0.1...v1.1.0) (2026-02-21)


### Features

* Autocomplete down/logs/exec actions from actually running jobs ([489beff](https://github.com/cycneuramus/nmgr/commit/489beff840e2447b0087a9b746d0efca4dc672ea))
* Migrate from Nomad CLI to HTTP API for up, down, and image actions ([62eb12a](https://github.com/cycneuramus/nmgr/commit/62eb12abe641ffd328441ce9ec99c9625e27df5f))


### Bug Fixes

* Catch IOError in readSpec ([8de15b9](https://github.com/cycneuramus/nmgr/commit/8de15b9c229972b990712b8559f4bcdea0a76819))
* Correctly check ignoreDirs ([4330c0f](https://github.com/cycneuramus/nmgr/commit/4330c0fb78b89053a6fafad8ea5ed194c474b306))
* Handle errors and improve robustness ([8e935d3](https://github.com/cycneuramus/nmgr/commit/8e935d340945d9bd606eb49435fa09860fd8a7f4))
* Revert to Nomad CLI for job submission since API can't do local HCL2 function parsing ([bb27cb9](https://github.com/cycneuramus/nmgr/commit/bb27cb94b5a45abc53a37109833787c6b1a12a92))

## [1.0.1](https://github.com/cycneuramus/nmgr/compare/v1.0.0...v1.0.1) (2025-10-14)


### Bug Fixes

* Properly support -d flag on 'down' ([7f9e748](https://github.com/cycneuramus/nmgr/commit/7f9e748b8a4d1b9d29a6bc82f85d989a9d6e8bab))

## [1.0.0](https://github.com/cycneuramus/nmgr/compare/v0.3.1...v1.0.0) (2025-04-21)


### ⚠ BREAKING CHANGES

* Complete rewrite in Nim

### Features

* Add 'edit' action ([c92ad86](https://github.com/cycneuramus/nmgr/commit/c92ad86078263dc912325bfc45953e551183a637))
* Complete rewrite in Nim ([c92ad86](https://github.com/cycneuramus/nmgr/commit/c92ad86078263dc912325bfc45953e551183a637))


### Bug Fixes

* Explicitly depend on 'nomad' executable ([c92ad86](https://github.com/cycneuramus/nmgr/commit/c92ad86078263dc912325bfc45953e551183a637))


### Performance Improvements

* Forego regex matching and parse HCL directly ([c92ad86](https://github.com/cycneuramus/nmgr/commit/c92ad86078263dc912325bfc45953e551183a637))
* Ingest default config and completion script at compile-time ([c92ad86](https://github.com/cycneuramus/nmgr/commit/c92ad86078263dc912325bfc45953e551183a637))
* Populate 'action' and 'target' registries at compile-time ([c92ad86](https://github.com/cycneuramus/nmgr/commit/c92ad86078263dc912325bfc45953e551183a637))

## [0.3.1](https://github.com/cycneuramus/nmgr/compare/v0.3.0...v0.3.1) (2025-03-15)


### Bug Fixes

* Exit after installing completion ([73277d6](https://github.com/cycneuramus/nmgr/commit/73277d6b5e2943d7a0b23315c142e2c7f12f7d81))


### Documentation

* Update README ([e41dde1](https://github.com/cycneuramus/nmgr/commit/e41dde102f1a39c5f9cf8cc3e6c619187ac7e3c6))

## [0.3.0](https://github.com/cycneuramus/nmgr/compare/v0.2.0...v0.3.0) (2025-03-04)


### Features

* Add exec command ([c27d9f3](https://github.com/cycneuramus/nmgr/commit/c27d9f36e1e7b93e485e125b55d075e421fbb21b))
* Up command updates job if spec changed ([a24de7b](https://github.com/cycneuramus/nmgr/commit/a24de7bafb1c584d9e147273a6227063a3174958))


### Documentation

* Add some docstrings and tweak comments ([a8ff487](https://github.com/cycneuramus/nmgr/commit/a8ff4870237dfa0f97b9c7181d349eb68e6c5f0d))
* Clarify custom filter matching ([acd6275](https://github.com/cycneuramus/nmgr/commit/acd6275aaeb76f6830501c5ba94b06da888a5351))
* Update README ([538e0d6](https://github.com/cycneuramus/nmgr/commit/538e0d63bdbb024a30a35a98310b74b14df282c1))

## [0.2.0](https://github.com/cycneuramus/nmgr/compare/v0.1.1...v0.2.0) (2025-02-19)


### Features

* Add --purge option to 'down' action ([c61a08a](https://github.com/cycneuramus/nmgr/commit/c61a08a57e48f31dde597d4b745aa56761b0b840))
* Add --version flag ([4f970c5](https://github.com/cycneuramus/nmgr/commit/4f970c5df2658daedf93e82de63960d77cd7f7a6))
* Include custom targets in completion ([c63658d](https://github.com/cycneuramus/nmgr/commit/c63658d66a56277ff9b29b240f4d5ded2a8112f5))


### Bug Fixes

* Support *.nomad job specs ([f14c782](https://github.com/cycneuramus/nmgr/commit/f14c78291d005a198c91ad50a40892aa8cf4c384))

## [0.1.1](https://github.com/cycneuramus/nmgr/compare/v0.1.0...v0.1.1) (2025-02-18)


### Performance Improvements

* Use generator instead of reading config files to memory ([70ed81d](https://github.com/cycneuramus/nmgr/commit/70ed81d73bc4e2a7c1b4859a60918a18e8e86d08))
