## 1.32.3 published and installed (2026-12-10)

- Owner approved the installed beta and publication. GitHub release is public: https://github.com/Hitshade/BuffTap/releases/tag/v1.32.3 . Source commit `73274eb90afca82039675e7a7d42e18282c31ca7`, release 477470829, asset 862858626. Asset digest and size verified.
- CurseForge file **10205695** submitted as Release for 1.60.1 with automatic publication; observed **Processing**, approval pending: https://www.curseforge.com/wow/addons/bufftap/files/10205695 . Embedded LibDBIcon relation retained. CDN download hash matches GitHub/local package; no duplicate upload.
- Package: 160 files, 7,971,780 bytes, SHA256 `9040c5df1e55dc655feb6c9843eb52fcbe2944cd8c9c8bb67da81190e1a9680b`. Only five version/note files differ from the approved beta; all other files match. Full beta suite 4,510 PASS / 0 FAIL reused at owner's explicit request; 57 Lua files compile and metadata/package checks pass. No full suite rerun during promotion.
- Stable installed to the existing Forever addon folder, all 160 files verified; backup `../releases/betas/installed-before-1.32.3-20261210-184540.zip`. Receipts under `../releases/receipts/BuffTap-1.32.3-{build,github,curseforge}.json` and `../releases/betas/BuffTap-1.32.3-installed.json`. No WTF/SavedVariables access. Owner can `/reload`.
- Preflight GitHub searches returned no open/recent issues or open PRs. No public comment replies requested or posted in this release. Native acceptance was owner-reported, not exhaustive combat taint/class/raid proof. Earlier publication holds below are historical and superseded by owner approval.

## 1.32.3 release preparation (2026-12-10)

Owner approved the installed beta and publication. Full mocked suite passed 4,510/0 on 1.32.3-beta1; owner explicitly requested reusing it rather than repeating the suite. Promotion changes only Engine/TOC version labels and three release-note records; all other 155 package files match the tested beta. All 57 Lua modules compile, ten in-game versions retained, 160-file ZIP byte/integrity verified. SHA256: `9040c5df1e55dc655feb6c9843eb52fcbe2944cd8c9c8bb67da81190e1a9680b`. No open/recent issues or open PRs found in the preflight GitHub check. Native acceptance is owner-reported, not exhaustive automated taint coverage. Publication receipts follow after submission.

## 1.32.2 published on GitHub; CurseForge processing (2026-12-10)

- Owner requested a full review and authorized publication if good. Repository-wide review: `docs/reviews/1.32.2-full-review.md`. No unresolved release blocker found. Existing beta fixes retained; additionally guarded restricted talent-diagnostics values and removed obsolete tooltip translations/comment. No broad refactor or native gameplay claim.
- Final release suite **4,442 PASS / 0 FAIL**, exit 0; all **57 Lua files compile**. Committed evidence will be `docs/reviews/1.32.2-full-suite.txt`. Preliminary run was stopped for the diagnostics fix and is not counted.
- Three release-note audiences reconciled; ten in-game versions; antarek and Skjoldur credited. Last preflight GitHub search found no open issues/PRs or new issues updated today. Earlier #13/#9 remain resolved, not new release claims.
- Package `../releases/BuffTap-1.32.2.zip`: 160 files, 7,963,312 bytes, SHA256 `e58d178139e3c9e14b568ea0bd5410488f4cbb3351e09be98b4796ea15b9e22c`. Verified every packaged file and ZIP integrity. No WTF/SavedVariables accessed.
- GitHub published: source `94f32d489d33f0f2799ca013b3b9f1f32e88071a`, release `477100049`, tag `v1.32.2`, asset `861657691`; ZIP size and GitHub digest match. https://github.com/Hitshade/BuffTap/releases/tag/v1.32.2 .
- CurseForge submitted as Release for 1.60.1, automatic publication, Embedded LibDBIcon retained. File `10197712`, last observed **Processing**, approval pending. Downloaded CDN ZIP SHA256 matches the package/GitHub asset. https://www.curseforge.com/wow/addons/bufftap/files/10197712 . No duplicate upload or public comment reply.
- Stable installed to the existing Forever addon folder; all 160 files verified. Backup `../releases/betas/installed-before-1.32.2-20261210-131651.zip`. Receipts `../releases/receipts/BuffTap-1.32.2-{github,curseforge,installed}.json`. Owner can `/reload`; no native gameplay verification claimed.

# BuffTap development record

## 1.32.0 published on GitHub and CurseForge (2026-12-09)
- Source bc9e35d8a4338b99cf5279785d88f504c58cc854 pushed to main, tag v1.32.0. GitHub release 475879346 public (not draft, not prerelease): https://github.com/Hitshade/BuffTap/releases/tag/v1.32.0 . Asset BuffTap-1.32.0.zip, 9,977,132 bytes, GitHub digest SHA256 c1403ae20c57878b2a2a9026b19a522b7c7d78f099fb717308c8a65737c7e50a, matches the local package (165 files).
- CurseForge file BuffTap 1.32.0 uploaded by the owner as Release for 1.60.1 and shown as the Main File; owner expects approval to go through. Project description replaced with the 1.32 text.
- CurseForge gallery rebuilt from assets/screenshots-1.32.0: banner kept, all older images removed, 14 new screenshots with titles and descriptions. Featured stars (Claude's suggestion, owner may change): in-game, My buffs, Party buffing, Cleanse, Nearby, Weapons, Consumables, Camping, Customize the reminder. Target, Blacklist and Profiles shots were not retaken.
- Replies posted on the CurseForge comments page: noci__ (Hunter Hawk/Cheetah fixed in 1.32.0, either aspect covers the other) and user_xb2mhgzoyizzvu2l (Firestone/Spellstone creation already on Weapons).
- Owner reports the in-game checks of the final build all look fine, including the Patch notes page fix and first-run onboarding. Claude did not observe the game itself.
- Open, unchanged: Auto flask order decision and the stale 71091 data label; watch list in the 1.32.0 final package entry.

## 1.31.1 published on GitHub; CurseForge submitted (2026-12-08)
- Owner requested frugal quick review using Claude's full suite; no tests rerun. Reviewed SoloPolicy isolation/default/fallback, Engine/Profiles integration and search; no immediate blocker. Claude's4320PASS/0FAIL/0moduleerrors evidence committed docs/reviews/1.31.1-full-suite.txt. Runtime files unchanged from tested candidate.
- Consolidated technical and CF notes into stable1.31.1 records; preserved beta history in docs/reviews/1.31.1-beta-history.md and original Claude ZIP as ../releases/betas/BuffTap-1.31.1-Claude-prepublication.zip. Rebuilt notes-only ZIP153files3805357bytes SHA2569cee028fa66900da372d47a0d04b56bdbe11570a7e1df2c609e117c94df85fc6. Old Claude manifest/hash at release root is superseded by ../releases/receipts/BuffTap-1.31.1-package.json.
- Source51c39bfaac507937a2a8833d3331cf0f429eaf3e pushedmain; GitHub release474537729 public https://github.com/Hitshade/BuffTap/releases/tag/v1.31.1 ; uploaded asset digest verified. No open GitHub issues/PRs at preflight.
- CurseForge10153175 submittedRelease/1.60.1/automaticpublication/embeddedLibDBIcon. Last observed Uploading, not Approved: https://www.curseforge.com/wow/addons/bufftap/files/10153175 . Prior1.31.0 Approved.
- Personal named reply to user_dkdbsgmt265ag8vb posted and visibly verified Comments174->175: yes possible, MybuffsSolo>Solo group spells>Prefer group versions; party/raidGreaterthreshold1; existingassignmentsandfallbackpreserved; thanked for prompting improvement. No other replies needed. No install this turn; local beta3 remains installed.


## 1.31.0 publication completed; CurseForge awaiting approval (2026-12-08)
- Source e26770a3454ed35d47f7b9c7c79edff1713d6ffa committed/pushed main; GitHub release474249213 is public: https://github.com/Hitshade/BuffTap/releases/tag/v1.31.0 . Asset size/checksum verified:3787754 bytes, SHA2563e9f236fec09553a79e9c6cd45b368ebee55bb57ed9537a59ceab3c94b6a1165.152files,56Lua modules,tenin-gameversions.
- Full mocked suite4103 PASS/0 FAIL completed BEFORE publication, committed evidence docs/reviews/1.31.0-full-suite.txt. Focused353/0 overlaps. Owner accepted beta layouts earlier; no independent native-game claim.
- CurseForge file10144420 submitted Release/Forever1.60.1/automaticpublication/embeddedLibDBIcon. Last authoritative status Under Review, not Approved: https://www.curseforge.com/wow/addons/bufftap/files/10144420 . It will publish automatically once approved. Browser extension debugger unavailable; native Chrome controls completed upload and preserved Markdown formatting.
- Named replies actually posted and visibly verified on original threads: Fastpoke settings search171->172 comments; chinibop food-order172->173. Food reply explains total carried stock, optional order, explicit preference, weaker-item warning. No old camp matter included. Live username confirms chinibop; earlier draft credit spelling chiniibop corrected in release.
- Review fixes: truthful Lowest stock first wording and cached over-level Auto preview/manual candidate filtering. Explicit unavailable selection preserved. All three note audiences consolidated; no runtime changes after passing full run. No open GitHub issues/PRs at release preflight. No issue closures needed.
- Release ZIP/receipts remain in ../releases and ../releases/receipts. No install performed in this publication step; existing local beta remains until update/reload. Canonical CF description not changed in this turn; earlier search-description draft remains available.


## 1.31.0 release prepared after independent review (2026-12-08)
- Owner authorized review, full validation, stable packaging/publication and named replies to search/food requesters. Reviewed Claude beta7; corrected stock wording (per-item total, not physical bag stacks), known over-level Auto previews/manual candidates, exact tooltip translations and live-verified credit spelling chinibop. Runtime mode smallest preserved for beta compatibility.
- Full stable-source suite 4103 PASS/0 FAIL, exit0, BEFORE publication; docs/reviews/1.31.0-full-suite.txt. Focused353/0 overlaps. One earlier interrupted run caught a revised tooltip-key mismatch, corrected before this final full run. No independent native game verification claimed.
- Exactly ten in-game versions; all56 TOC Lua modules compile;152 package files byte-verified. Package SHA256 3e9f236fec09553a79e9c6cd45b368ebee55bb57ed9537a59ceab3c94b6a1165. Used previous stable allowlist plus SettingsFinder; unused local sounds excluded, existing beta packages preserved.
- GitHub preflight: no open issues/PRs. Stable notes consolidated independently for players/GitHub/CF. Publishing/replies pending; do not infer completion from this entry.


## 1.30.16 publication complete and full validation passed (2026-12-08)
- Source179b496b9b4458c36aa463886eba7406917e1ef2 pushedmain. GitHub release473435235 v1.30.16 public https://github.com/Hitshade/BuffTap/releases/tag/v1.30.16 . Assetdigestverified e50d481afaa1590c55e8c8e6b52a3e95579ee6cbdbc32591b8486b23b6a74d81 (151files,3,768,974bytes). Runtimeidenticalacceptedbeta; no subsequentcodechanges.
- Fullmockedrelease completed3995 PASS/0 FAIL, exit0, docs/reviews/1.30.16-full-release.txt. RuncompletedAFTERinitialGitHub/CFsubmission; donotpretenditprecededpublication. Ownerexplicitlysaidfinishthispublishsincecommitted. PolicyAGENTS.mdnowrequiresfullsuiteBEFOREeveryfuturepublicreleaseunlessownerexplicitlywaivesforthatpublication. Initialfocused169/0overlapsfull.
- CF10131905 submittedRelease/1.60.1/autopublish/embeddedLibDBIcon; lastobservedUploading,notApproved. https://www.curseforge.com/wow/addons/bufftap/files/10131905 . Prior1.30.15confirmedApproved. NoopenPRs/newissuesinpreflight; noissueclosure.
- Namedrobotrex71457replyposted/visiblyverified Comments168->169: useonlydesiredfeatures, disableotherpagefeatures/untickMybuffs, leaveglobalEnableon; codestillloadsbutdisabledfeaturesstopnormalreminderwork. ExplainednewWeaponsdropdownandCFapprovalpending. Nozero-resourcepromise.
- Stableinstalledoverbeta,backupandall151hashesverified,WTF/SavedVariablesuntouched./reloadrequired. Receiptsandindependentnotes../releases/receipts/BuffTap-1.30.16*. PublishedZIPnotesreflectprevalidationstate; GitHubwebnotesgetvalidationaddendumratherthanreplacingthealreadyuploadedZIP. All55modulesload;tenin-gameversions. Owneracceptedplacement, noindependentnativegameplayclaim.


## 1.30.15 published and Fastpoke replied (2026-12-06)
- Owner authorized exception-cleanup fix/publication/reply. Source48b5140fbdb7e623b217c52da6ff75bdb7d60fe0 pushedmain. GitHub release471814018 v1.30.15 public https://github.com/Hitshade/BuffTap/releases/tag/v1.30.15 . Uploaded asset digest verified a604879f0e9b840c8d250c4584068d659fed7286a0528380764d4d4b5f875b0a (151files,3,767,755bytes). Earlier Claudepackagehash obsolete.
- Final exception-safe probe fix263 focused PASS/0 FAIL; prior Claude full3971/0 beforecleanup, no fullrepeat or implied postcleanupfullrun. All55modulesload,tenin-gameversions. Three cleanup regressions registered. Stronger-buff persistentstall remainsunreproduced; no claimedfix.
- CurseForge10106178 submitted Release/1.60.1/automaticpublication/embeddedLibDBIcon; lastobserved Uploading, NOT Approved. https://www.curseforge.com/wow/addons/bufftap/files/10106178 . Prior1.30.14 confirmedApproved. No openGitHub issues atpreparation; no unrelatedclosuresneeded.
- Fastpoke namedreply posted andvisiblyverified Comments165->166 onlatest visibility/stall report: implemented liveverifieddeferredrows, bindingmoveson androwclickretry, unavailableplatesstillremoved; requestfullDiagnosticswhilelastingstallbeyond10spresentbeforeReload/Restore andonlyextraquestionbindingvsrow. No duplicateoldercommentreply.
- Installed correctedstable overbeta2 withbackup,all151hashesverified;SavedVariables/WTFuntouched./reloadrequired. Receiptsandindependentaudiencenotes ../releases/receipts/BuffTap-1.30.15*. No self-escape feature shipped. Previous review-only/releasehold entries superseded.


## 1.30.14 publication and replies (2026-12-06)
- Owner accepted beta2 layout and authorized stable publication, personal replies and closure. Source25589137310b3a9fa556bee04ddda293339affdb pushed to main. PR12 original commits preserved through merge a82a01d894a869e1e632350e7fc066548b9e2355; GitHub confirms merged/closed. No contributor permissions changed.
- GitHub release471628995 / v1.30.14 public: https://github.com/Hitshade/BuffTap/releases/tag/v1.30.14 . Uploaded asset SHA256 matches8a9643ec604336f32d39ea842a6c57afd01446cc7861ba292ccccb4740ca9a22;151 files,3,765,870 bytes. Full mocked suite3960 PASS/0 FAIL (exit0),55 Lua modules load. Approved beta2 runtime unchanged; only five version/note files differ. Owner visual acceptance only, no independently claimed native gameplay tests.
- CurseForge file10102197 successfully submitted Release/1.60.1/automatic publication/embedded LibDBIcon. Last verified Under Review, NOT Approved: https://www.curseforge.com/wow/addons/bufftap/files/10102197 . Prior1.30.13 file10071014 verified Approved. Dashboard required one reload after upload before listing populated.
- Posted and visibly verified personal CurseForge replies to Jackster_s (threshold9999) and Fastpoke (Nearby quiet option, separate Manual consumable hover correction, diagnostic followup if suitable carried foods remain absent). Comments161->163. Older chinibop/ConanG/Papy72/etc already had replies; no duplicate responses posted.
- Posted GitHub thanks to tinect on PR12 comment7467100846 and abrockhoff on issue13 comment7467101695. Issue13 closed completed with confirmed mutation. PR12 merged via preserved original ancestry, not closed as rejected. Contributors thanked in all three note audiences and credits.
- Stable installed over beta2 with backup,151 files byte-verified; WTF/SavedVariables untouched. /reload required. All build/install/upload/reply receipts plus audience-specific notes under ../releases/receipts/BuffTap-1.30.14*. No outstanding local implementation/publication tasks beyond CF moderation. Earlier paused instructions are superseded.


## 1.30.13 publication receipt (2026-12-05)
- Source 15b1626017052571ebd57a71c8e84e407b3ea06f pushed to main. GitHub release 470710454, v1.30.13 public: https://github.com/Hitshade/BuffTap/releases/tag/v1.30.13 . Uploaded ZIP digest verified: e8c026836bd088786ce5e7b680f9e89dcc08b36c507afbf4b783da8469ccc685 (151 files, 3,760,938 bytes).
- CurseForge file 10071014 successfully submitted as Release/1.60.1/automatic publication with Embedded LibDBIcon preserved. Last observed Uploading, not Approved: https://www.curseforge.com/wow/addons/bufftap/files/10071014 . Previous 1.30.12 Approved.
- Full mocked release suite 3,918 PASS / 0 FAIL; 55 modules load/compile; focused evidence 192/0 overlaps full suite. No independent native revival verification claimed. Installed stable over beta with backup and all 151 files byte-verified; SavedVariables untouched. Reload required. Receipts and separate technical/player notes under ../releases/receipts/BuffTap-1.30.13*.
- No additional public reply posted for this publication; demongodlikee settings/Utility/BG explanation already posted and verified in preceding task. Do not duplicate it.



## 1.30.13 release validated (2026-12-05)
- Owner authorized packaging/publication to GitHub and CurseForge after installed beta. Fresh GitHub issue search empty, origin/main refreshed unchanged. Previous CF 1.30.12/10063655 confirmed Approved.
- Full mocked release suite 3,918 PASS / 0 FAIL, docs/reviews/1.30.13-full-suite.txt; focused 192/0 overlaps full coverage. No further runtime changes from beta; stable version/three note audiences prepared. Native revival reproduction not independently verified. No additional reporter reply requested; existing demongodlikee settings/BG explanation already posted.



## 1.30.12 publication receipt (2026-12-05)
- Source 10afdba2d6b5fa902588db164e4b6db528c97594 pushed to main. GitHub release 470487102, v1.30.12, public: https://github.com/Hitshade/BuffTap/releases/tag/v1.30.12 . Server asset digest verified against ZIP: adda715ce3b26de7df0342d885cf334cb2eb54223a8caa9d04727b073c464f65 (151 files, 3,760,353 bytes).
- CurseForge file 10063655 successfully submitted as Release/1.60.1/automatic publication with Embedded LibDBIcon retained. Last observed Processing, not Approved: https://www.curseforge.com/wow/addons/bufftap/files/10063655 . Previous 1.30.11 Approved.
- Named reply to Gisborne posted and visibly verified on the blessing comment, Comments 146 -> 147. Explains unknown-owner restriction relaxed only for solo outdoor Nearby, existing fallback setting, cast memory, unchanged groups/dungeons, pending CF approval. Does not claim a reproduced personal failure. Do not repost. Earlier combat reply remains separate.
- Full mocked release suite 3,909 PASS / 0 FAIL; all 55 modules load/compile. Final release installed over beta with backup, all 151 files byte-verified; SavedVariables untouched. Reload required. Native open-world reproduction not claimed. Receipts and independent audience notes under ../releases/receipts/BuffTap-1.30.12*.



## 1.30.12 release validated (2026-12-05)
- Owner authorized stable publication and named reply to Gisborne. Fresh GitHub recent-issue search empty; origin/main refreshed and unchanged. CurseForge 1.30.11 confirmed Approved.
- Full mocked release runner completed 3,909 PASS / 0 FAIL. An unnecessary outer summary wrapper referenced nonexistent counters after completion; no test failed and no suite rerun needed. Prior fixture failure corrected before full run. Native open-world result not independently verified. Approved beta runtime unchanged except stable version/notes.
- Solo outdoor Nearby fallback only; explicit existing setting, bounded session cast memory, possible initial replacement documented. Group/instance/direct Target rules unchanged. Public reply must describe a possible cause rather than claim Gisborne's exact report reproduced.



## 1.30.11 publication receipt (2026-12-03)
- Reviewed integration commit **a1583c4**; original contributor history retained in **3b6d93f1caecd2a66784cfc2c07963c36acc4338**, with source tree identity verified before/after history integration. Both original tinect commits are ancestors of main; integration also carries Co-authored-by attribution. No access grants.
- GitHub release **468128312**, tag v1.30.11, public: https://github.com/Hitshade/BuffTap/releases/tag/v1.30.11 . Uploaded ZIP digest verified. CurseForge file **10015182** submitted as Release for 1.60.1, automatic publication, existing Embedded LibDBIcon retained. Last observed **Uploading**, not Approved: https://www.curseforge.com/wow/addons/bufftap/files/10015182 . Prior 1.30.10 confirmed Approved.
- Full mocked release suite **3,870 PASS / 0 FAIL**; all **55** Lua modules load/compile; focused integration **356/0** overlaps full run. Owner accepted beta; exhaustive native roster/chat or native-speaker review not claimed. ZIP **151 files**, **3,756,519 bytes**, SHA256 **2f5a7453dc758883af3145a21d99d6f19e80ac10bf47bee193372947a50b5f4a**.
- GitHub confirms **PR #10 and #11 closed AND merged**, merge commit 3b6d93f, after original histories were pushed. No redundant manual closure needed. Personal release acknowledgments posted: https://github.com/Hitshade/BuffTap/pull/10#issuecomment-7387204643 and https://github.com/Hitshade/BuffTap/pull/11#issuecomment-7387206042 . Dedicated tinect thank-you line in PatchNotes, technical Thanks section, standalone CF thanks and both CREDITS files. Do not repost.
- Installed final 1.30.11 over accepted beta and byte-verified all 151 files. Backup ../releases/betas/BuffTap-before-1.30.11-release.zip. Saved settings untouched. Owner needs /reload. Receipt and three-audience extracts under ../releases/receipts/BuffTap-1.30.11*. This supersedes beta uncommitted/unpublished/not-installed statuses below.

## 1.30.11 validated release (2026-12-03)
- Full mocked release suite **3,870 PASS / 0 FAIL**, evidence docs/reviews/1.30.11-full-suite.txt. Focused integration evidence **356/0** overlaps full coverage. All **55** Lua modules load/compile; ten in-game versions retained. Owner accepted installed beta; exhaustive native roster/chat and native-speaker verification not claimed.
- Dedicated thank-you line for tinect in PatchNotes, dedicated Thanks section in technical CHANGELOG, standalone CurseForge thank-you and root/packaged CREDITS. Both PR source heads unchanged from review. Public publication and personal PR thanks/closure authorized. No changes beyond accepted runtime plus final version/notes.

## 1.30.10 publication receipt (2026-12-02)
- Source **ac95744deb38fb6fb7eac89dc839219d65233e07** pushed to main. GitHub release **466808626**, tag v1.30.10, public: https://github.com/Hitshade/BuffTap/releases/tag/v1.30.10 . Uploaded asset digest verified against packaged ZIP.
- CurseForge file **9976265** submitted as Release for **1.60.1**, automatic publication, existing Embedded LibDBIcon-1.0 relation retained. Last observed **Processing File**, not Approved: https://www.curseforge.com/wow/addons/bufftap/files/9976265 . Previous 1.30.9 confirmed Approved.
- ZIP **151 files**, **3,747,483 bytes**, SHA256 **b5c7fd67893edf5d01495b1caef4e90e07af52bc1a46d2b778c3239c2405ce53**. All 55 TOC Lua modules load/compile. Focused BG run 163/0. Full corrected-runtime run 3,813 PASS / 1 FAIL due solely to obsolete Druid layout expectation; test expectation updated and affected run 320/0. No unresolved failures, no repeat full run for a test-only correction. Original full log preserved honestly. No native BG test claimed.
- Posted and verified named reply to **user_qgcre5cpsukgxn3x** on https://www.curseforge.com/wow/addons/bufftap/comments . Includes opt-in setup, current personal rebuff/hidden-state limits, unavailable automatic BG group selection and consideration (not commitment) of future static group-buff list. Explains submitted/awaiting approval. Do not repost.
- Replaced installed beta with final release and byte-verified all 151 files at C:/World of Warcraft/_forever_/Interface/AddOns/BuffTap. Backup ../releases/betas/BuffTap-before-1.30.10-release.zip. Saved settings untouched; owner needs /reload. Receipt/note files under ../releases/receipts/BuffTap-1.30.10*. This publication supersedes historical uninstalled/unpublished beta statuses below.

## 1.30.10 release preparation (2026-12-02)
- Final validation: complete corrected-runtime run reached 3,813 PASS / 1 FAIL, solely an obsolete Combat expiry position DRUID expectation (-510 versus new uniform -478). Updated that test only; affected layout run 320 PASS / 0 FAIL, including corrected Druid and Paladin expectations. No unresolved failures. Full suite not repeated for this test-only adjustment; do not relabel its original 1-failure log as a clean full run. Evidence docs/reviews/1.30.10-full-suite.txt and 1.30.10-layout-followup.txt. Focused BG evidence remains 163/0; 55 Lua modules compile. No native BG verification.
- Owner authorized packaging, publication to GitHub/CurseForge and a named reply to user_qgcre5cpsukgxn3x about improved personal BG buffs, continuing automatic group restrictions, and possible future static group list. No static group UI implemented or promised.
- Fresh GitHub connector open list empty; direct public recent-issue API confirms #9/#8/#7 closed, no newer open reports. Fetched origin/main matches HEAD. Previous CurseForge 1.30.9 confirmed Approved in author dashboard.
- Promoted installed beta source/notes to 1.30.10; source gameplay still awaits native BG verification. First full run exposed two existing Hunter tests: party-wide Pack/Wild aspects must stay excluded from personal selection. Restored the existing personal-aspect whitelist and restarted full suite. Initial interrupted log is historical, not passing release evidence.
- Three independent note audiences retain default-off setup, witnessed-death trigger, existing icon/binding/out-of-combat scope, uncertain other-caster/expiry/dispel limits and reporter credit. CF form prepared with player notes, Release, 1.60.1, automatic publication and existing Embedded LibDBIcon dependency; no archive submitted yet. Reply draft in ../releases/receipts/BuffTap-1.30.10-user-reply.txt.

## 1.30.9 publication receipt (2026-12-02)
- Source **4356be681ef62dbec26131d40e91184d7babbaac** pushed to main. GitHub release **466659842**, tag v1.30.9, public: https://github.com/Hitshade/BuffTap/releases/tag/v1.30.9 . Uploaded asset SHA256 matches local ZIP.
- CurseForge file **9973312** submitted as Release for 1.60.1 with automatic publication and existing Embedded LibDBIcon-1.0 dependency. Last observed **Uploading**, not Approved: https://www.curseforge.com/wow/addons/bufftap/files/9973312 . Previous 1.30.8 verified Approved.
- ZIP 151 files, 3,743,329 bytes; SHA256 **f45db1627494cdc1b07f83cc2a299b8e5ad61dd28bac9a336e16b674f8ff8199**. Full mocked suite **3,772 PASS / 0 FAIL**, 55 Lua modules compile. Scope comparison matches Camping.lua, proximity tooltip/four locales and five version/note files. Final affected camping run 228/0 overlaps full result. No native-client test claimed.
- Named thanks and explanation posted/verified at https://github.com/Hitshade/BuffTap/issues/9#issuecomment-7353383548 . Explained expiry-only exception, preserved missing/partial proximity preference and optional Sound switch; GitHub availability/pending CF approval. **#9 closed as completed**, verified. Invite reporter to report persistence after updating. Do not repost.
- No local installation requested/performed. Saved settings untouched. Build/release/CF/issue receipts and independently authored notes under ../releases/receipts/BuffTap-1.30.9*. This receipt supersedes historical pending states below.


## 1.30.9 release preparation (2026-12-02)
- Owner authorized publication, named reply and closure of GitHub #9. Fresh open-issue review returned only #9; no comments/new scope. B-nayas credited in all three independently authored note audiences.
- Version 1.30.9 prepared for the narrowed active-expiry exception. Full release suite completed: 3,772 PASS / 0 FAIL, exit 0; 55 Lua modules compile, ten in-game versions retained. Log docs/reviews/1.30.9-full-suite.txt. Focused final evidence remains 228/0; broader draft evidence is historical. No native-client proof claimed.
- CurseForge 1.30.8 confirmed Approved. 1.30.9 form prepared; no upload yet. No local installation requested.


## 1.30.8 publication receipt (2026-12-01)
- Source **e4c73a44747886d54126fe746a293e2db7bb65f1** pushed to main. Public GitHub release **465550620**, tag v1.30.8: https://github.com/Hitshade/BuffTap/releases/tag/v1.30.8 . Uploaded asset digest matches local ZIP.
- CurseForge file **9958079** submitted as Release for 1.60.1 with automatic publication and existing Embedded LibDBIcon-1.0 relation. Last observed **Uploading**, approval not yet verified: https://www.curseforge.com/wow/addons/bufftap/files/9958079 . Previous 1.30.7 confirmed Approved.
- ZIP 151 files, 3,742,441 bytes; SHA256 **e7a8e7936f8f2f9ac228913d036bdf8e8b11abdd078c40483e7fa34adf5317e9**. Full mocked suite 3,752 PASS / 0 FAIL; all 55 Lua modules compile. Only Nearby.lua and the five version/note files differ from stable 1.30.7. No native test claimed. Receipts ../releases/receipts/BuffTap-1.30.8*.
- Named reply to **moe0110** posted and verified (Comments 140 -> 141). Explained independent missing-blessing requests and unchanged three-minute cooldown per player; receiving a blessing does not reset the wait. Mentioned pending CurseForge approval. Do not repost.
- No local installation requested or performed. Saved settings untouched. This receipt supersedes pending/unpublished statements in the historical preparation records below.


## 1.30.8 release preparation (2026-12-01)
- Owner authorized publication and reply to moe0110. Fresh GitHub checks found no open issues and none updated since Dec 1. No additional scope.
- Stable version/three independent note audiences prepared with moe0110 credit and unchanged three-minute per-player request cooldown. Runtime delta is confined to independent missing-blessing selection in Nearby.lua; ordinary casting/assignments and SendChatMessage/cooldown handling unchanged. Settings unchanged. Full release suite completed: 3,752 PASS / 0 FAIL, exit 0; all 55 Lua modules compile and ten in-game note versions retained. Evidence docs/reviews/1.30.8-full-suite.txt.
- CurseForge 1.30.7 confirmed Approved. New release form is prepared as Release/1.60.1/automatic publication, Embedded LibDBIcon-1.0 retained. Reply draft awaits successful submission. No local installation requested.


## 1.30.7 publication receipt (2026-12-01)
- Source **10a10b2af145b6b241563d5fdad80bc155211d64** pushed to main. GitHub release **464381351**, tag v1.30.7, public: https://github.com/Hitshade/BuffTap/releases/tag/v1.30.7 . Server asset digest matches local ZIP.
- CurseForge file **9943998** submitted as Release for 1.60.1 with automatic publication and existing LibDBIcon-1.0 Embedded Library. Last observed **Processing**, not Approved. https://www.curseforge.com/wow/addons/bufftap/files/9943998 . Previous 1.30.6 confirmed Approved.
- ZIP 151 files, 3,742,418 bytes; SHA256 **79828ce72a5a7f681cd67d9d98ad88b6ca772f2d41cde5217596fcf27ad13007**. Receipts ../releases/receipts/BuffTap-1.30.7*. Full mocked suite 3,728 PASS / 0 FAIL; all 55 Lua modules compile. Only five version/note files differ from beta2. Native equipment use/stacking remains unverified.
- Named reply to **user_wd9jcv476g95ecdl** posted and verified under their Headmaster's Charge comment (Comments 138 -> 139). Explained Utility > Choose, independent Censer selection, equipped-only use, Auto/manual activation, own-aura scope and pending approval. Do not repost.
- No local stable installation requested or performed; installed beta1 unchanged. No saved-settings files accessed.


## 1.30.7 release preparation (2026-12-01)
- Owner authorized packaging, GitHub/CurseForge publication and a named reply to user_wd9jcv476g95ecdl. Current GitHub review found no new blocking issue; known food issue #8 remains resolved.
- Full mocked release suite: **3,728 PASS / 0 FAIL**, exit 0; evidence docs/reviews/1.30.7-full-suite.txt. Earlier affected run 202/0 overlaps this result. All 55 Lua modules compile. Stable promotion changes only five version/note files from beta2. Native equipment use/stacking remains unverified; owner accepted beta layout.
- Three independently authored note audiences include the requester credit and equipped-only, explicit-selection behavior. No stable local installation requested; installed beta1 remains unchanged. Publication receipts will follow.


## 1.30.6 publication receipt (2026-11-30)
Source f8862c2 pushed; GitHub release 463803440 / v1.30.6 public, asset SHA256 verified. CurseForge file 9935234 submitted as Release for 1.60.1 with automatic publication; last observed Under Review. Previous 1.30.5 verified Approved. Reporter tholo thanked by name in all three note audiences and GitHub #8; reply 7288567856 verified and issue closed as completed.

ZIP 151 files, 3,740,261 bytes; SHA256 bc7d21b0d85a6a8edd08134113541ac1ae5fd277e8a9314f5c8bd88b30500eba. Full mocked suite 3,702 PASS / 0 FAIL; 55 Lua modules compile. No native food test or local installation claimed. Receipts ../releases/receipts/BuffTap-1.30.6*.

## 1.30.6 release preparation (2026-11-30)
Food audit prompted by tholo's GitHub #8: eight additions and two corrections, 127 current item-use mappings verified against client 71139, 320 fresh tooltips and public addon comparisons. Original 119-food Auto order and saved choices preserved. Seasonal scripted effects retained; no runtime gates or settings migration changed.

Owner authorized publication and issue reply/closure. Three independently authored note audiences prepared with named thanks. Full release runner **3,702 PASS / 0 FAIL**, exit 0; all 55 Lua modules compile. Earlier affected run 478/0 overlaps. No native food test claimed. Final external receipts follow.

## 1.30.5 release (2026-11-28)
Localization refresh fixes and account-wide Automatic/English override under Customization > Interface. Filled the 147-key locale gap, consolidated duplicate keys and corrected confirmed wording. Xprit44 credited by name; translation drafts remain LLM-assisted and open to native corrections. Owner accepted installed beta placement.

109 dedicated localization checks passed, zero failed; separate affected Supplies/profile run 895 passed, zero failed (overlapping baseline checks). All 55 modules compile; no full-suite rerun claimed. Source ecc1657; GitHub release 461920709 / v1.30.5 public. CurseForge file 9879230 submitted, last observed Processing. Stable installed with backup and 151-file verification. Package 3,724,712 bytes; SHA256 b9cf1515bb35251a1e6c4e135a22521d0286a6fdd85cb6c82955f442eb0cd37e. Requested Xprit44 reply posted and verified. Receipts ../releases/receipts/BuffTap-1.30.5*. Previous 1.30.4 verified Approved.

## 1.30.4 release (2026-11-28)
Removed the out-of-combat three-second cleanse cutoff; positive remaining lifetime remains eligible during selection and input validation. Expired effects still rejected. Combat native controls unchanged. Owner accepted installed beta; 114 focused mocked checks passed, zero failed; all 55 modules compile. No full-suite rerun or native combat testing claimed.

Source 3f9e5a6; GitHub release 461821094 / v1.30.4 public. CurseForge file 9876065 submitted, last observed Processing, approval pending. Stable installed with backup and all 151 files verified. Package 3,709,680 bytes; SHA256 d5436e3337fe50de7288bd9b34b9170cdbd40cba5d445e01e582b7f9d1a544e3. Receipts under ../releases/receipts/BuffTap-1.30.4*. Previous 1.30.3 verified Approved.

## 1.30.3 release (2026-11-28)
GitHub #7 by Pepperybacon: all group spell thresholds can be 1 through 5, including Greater Blessings. Existing defaults retained. Updated normalization, contexts, per-buff settings, UI and slash guidance. Named credit in all three release-note audiences. 414 focused mocked checks passed, zero failed; 55 modules compile. No full-suite rerun or native test claimed.

Source 21b0f94 pushed; GitHub release 461760610 / v1.30.3 public. CurseForge file 9874434 submitted as Release for 1.60.1, automatic publication; last observed Uploading. Stable installed with backup, 151 files verified. ZIP 3,709,370 bytes, SHA256 7d1eef1bf5d1fe249dbece432fbf5d379f5ca573828e2c630f6ef8c0bf42d4c2. Receipts under ../releases/receipts/BuffTap-1.30.3*. Previous 1.30.2 CurseForge file confirmed Approved.

## 1.30.2 release (2026-11-27)
Owner accepted the researched group-buff beta and authorized publication. Corrected default usefulness versus explicit exclusions, pets, paired raid-wide scope, minus-ten recipient ranks, PvE-instance PvP gating and bounded failed-group recovery. Reagent semantics unchanged; diagnostics expanded. The reporter's exact setup has not been reproduced.

Full mocked release suite: 3,632 PASS / 0 FAIL; all 55 Lua modules compile. Promotion changes only five version/notes files from accepted beta. Package: 151 files, 3,708,938 bytes; SHA256 f5a643727ab7c19bbf43da205d30937960986d69f6e5aa8819a0af6e4c2376ff. Receipts under ../releases/receipts/BuffTap-1.30.2*; source ffb1238 and GitHub release 461302615 / v1.30.2 public. CurseForge file 9862618 submitted, last observed Uploading. Stable installed with backup and 151-file verification; requested reporter reply posted. Final evidence in docs/HANDOFF.md.

## 1.30.1 release (2026-11-27)
Local fixes from the 1.30.0 review: reuse combat controls/native slots, skip unchanged grid layout, correct Elixirs/Utility location explanations, complete combat-control localization and explain bypassed combat click safeguards. Stable gameplay intent/settings unchanged. Owner accepted the local beta and approved publication.

Affected verification: 1,222 mocked scenarios passed, zero failed; final 158 allocation/palette checks passed, zero failed. All 54 Lua modules compile. Final release verification: 3,600 mocked checks passed, zero failed; all 54 modules compile. Owner accepted the beta. Promotion changes only five version/notes files. 150-file ZIP, SHA256 032c250746b16d82c5051da2104231e05cd961c107f57f0a6e1e11210e5e362c. Published source e7f8036; GitHub release 461000821 / tag v1.30.1. CurseForge file 9854529 submitted as Release for 1.60.1 with automatic publication; last observed Uploading, approval pending. Stable installed with backup, all 150 files verified. Receipts under ../releases/receipts/BuffTap-1.30.1*.

Detailed current work, validation and installation state: [docs/HANDOFF.md](docs/HANDOFF.md).

## Previous release: 1.30.0
- Source 6a1f3d3; receipt follow-up 071019e. GitHub release 460955231, tag v1.30.0, public.
- CurseForge file 9853287 submitted as Release for 1.60.1 with automatic publication; Approved, verified during 1.30.1 preparation.
- 150-file ZIP, 3,710,138 bytes, SHA256 945601e9ca9259ac9754b9a5e1ad6862a60922620a5c35c52b5d44d3c6f37035. Receipts under ../releases/receipts/BuffTap-1.30.0*.
- Full release run: 3,584 passed, zero failed; all 54 Lua modules compile. Evidence in docs/reviews/1.30.0-full-suite*. Owner confirmed self and group combat cleansing. Mocks do not establish native secure interoperability for later changes.
- Published description and requested user reply updated. Installed with backup and all 150 files verified; no saved-settings access.

## Historical records
The complete previous record is retained at [docs/archive/handoffs/DEVELOPMENT-through-1.30.0.md](docs/archive/handoffs/DEVELOPMENT-through-1.30.0.md). Earlier handoff details are archived alongside it. Use the current handoff for present status and working rules.
