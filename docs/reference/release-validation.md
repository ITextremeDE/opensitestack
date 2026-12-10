# Release validation

Run the reproducible package gate from a clean checkout with each supported Node.js major (24 and 26) and the
repository-declared pnpm version:

```bash
pnpm install --frozen-lockfile
pnpm release:check
```

Install pnpm 11.21.0 explicitly if necessary; Node 26 does not bundle Corepack.

The gate runs lint, unit tests, documentation-link validation, package and
reference-application builds, type checks, the dependency audit, and a dry-run
of the public tarball. Review the printed tarball contents before publishing.
The regular Quality workflow also runs the full dependency audit on Node 24 and 26.

Validate the packed tarball in the affected reference consumers before every
publication. Install the tarball without committing its temporary package and
lockfile changes. Each selected consumer must run its complete `pnpm check` and
`pnpm audit --audit-level=low`.

Each reference consumer runs a daily `OpenSiteStack candidate` workflow in its
own repository. The shared `consumer-check.yml` workflow checks public `main`
for changes to the package or its build inputs since the latest reachable
version tag. When those inputs differ, it packs that revision, installs the
archive in the consumer, and runs its quality check and audit. Manually
dispatch the consumer workflow to test public `main` regardless of that diff.
Nightly runs are compatibility checks. For release approval use the shared
archive procedure below. The consumer workflow has read-only repository
access and no deployment steps. Pin the reusable workflow to a reviewed
OpenSiteStack commit in each consumer repository.

Use this impact matrix as the minimum gate:

| Changed package area | Required reference consumers |
| --- | --- |
| Consent manager or analytics runtime | AVAL, ITextreme |
| Registry, content, publication, SEO, themes, components, or Next.js adapters | AVAL, ITextreme, Jürgen Schadek/JARON |
| Markdown adapter | AVAL plus every consumer importing `opensitestack/markdown` |
| Package metadata, exports, peers, or build output | AVAL, ITextreme, Jürgen Schadek/JARON |

If a diff crosses multiple rows, use the union of their consumers. For a major
release, always validate all three. Record intentional Next.js minor
differences against the [compatibility matrix](compatibility.md); do not add
test aliases or private package entry points to hide them.

For each consumer, record the tested tarball filename, package version, commit,
Node.js and pnpm versions, commands, and result in the release evidence. A
consumer failure blocks publication until fixed or explicitly removed from the
supported matrix.

The current candidate evidence is recorded in
[OpenSiteStack 1.0.4 release evidence](release-evidence-1.0.4.md).
Earlier release evidence remains a historical record of that release.

Review production dependency licenses with `pnpm licenses list --prod` and
investigate any package without a recognized license before release.

## Publish

1. Confirm versions, changelog date and clean release diff, then merge the
   validated source. Run **Prepare OpenSiteStack release candidate** on `main`.
   It packs one archive and attaches it to a GitHub prerelease marked as a
   candidate. The workflow summary records the tag, source commit and SHA-256.
2. In each of AVALweb, ITextreme and Jürgen Schadek/JARON, run **OpenSiteStack
   candidate** on `main` with the same `release-candidate` and `release-sha256`
   inputs. Each job downloads those bytes, verifies the SHA-256 before
   installing, runs the complete consumer checks and saves its proof on success.
3. Download `opensitestack-candidate.tgz` from that prerelease. Verify the three
   successful consumer runs against the archive you intend to publish:

   ```bash
   bash scripts/verify-release-consumers.sh "$candidate_tag" \
     ./opensitestack-candidate.tgz "$aval_run_id" "$itextreme_run_id" "$personal_run_id"
   ```

4. Publish that exact verified archive with `npm publish ./opensitestack-candidate.tgz --access public`.
   Download the registry archive and compare its integrity with the tested
   candidate. Create the matching signed or annotated version tag and GitHub
   release for the source commit recorded by the candidate workflow.
5. Install the exact registry version in each selected consumer and rerun its
   checks before deployment.

## Roll back

npm versions and Git tags are immutable. If publication is defective, restore
consumers to their previous lockfiles and publish a corrected patch version; do
not overwrite or silently retag the release.

## Repository-only quality changes

For changes confined to repository tooling, documentation and `examples/basic`,
run `pnpm check`, `pnpm test:browser` and `pnpm quality:budgets` on the Node 24/26
CI matrix. Review the complete diff and retain synthetic raw evidence. If the
published package files, exports and public contracts are unchanged, publish the
repository changes without inventing a new npm version or rolling consumers.
A package change still follows the full tarball/consumer gate above.
