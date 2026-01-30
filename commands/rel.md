# Ruby Gem Release Workflow

You are tasked with releasing a Ruby gem. Follow these steps in order:

## 1. Analyze Changes
- Use `git diff` and `git log` to understand all changes since the last release
- Determine the appropriate version bump (major.minor.patch) based on:
  - MAJOR: Breaking changes or significant rewrites
  - MINOR: New features, enhancements
  - PATCH: Bug fixes, minor improvements

## 2. Update Version Numbers
- Find and update the version in the gemspec file (*.gemspec)
- Search for version constants/variables in the application code:
  - Look for patterns like: `@version = '`, `VERSION = '`, `version = '`
  - Common locations: bin/*, lib/**/*.rb, main application file
  - Update ALL occurrences to match the new version
- The version should follow semantic versioning (e.g., 7.1.3)

## 3. Document Changes
- Update CHANGELOG.md (or create it if missing) with:
  - New version number and date
  - Clear bullet points describing all changes
  - Group by type: Added, Changed, Fixed, etc.
- If no CHANGELOG exists, create one with proper formatting

## 4. Update README.md
- Update version references if any
- Add documentation for new features
- Update examples if behavior changed
- Ensure installation instructions are current

## 5. Commit Changes
- Create a git commit with all version/documentation updates
- Use commit message format: "Version X.Y.Z: Brief description of changes"
- Include the standard co-authorship footer

## 6. Build and Release Gem
- Make sure to add a short comment for the released version in the gemspec description
- Build the gem: `gem build <project>.gemspec`
- Push to RubyGems: `gem push <project>-<version>.gem`
- Create git tag: `git tag <version>`
- Push to GitHub: `git push && git push --tags`

## Important Notes
- ALWAYS search the entire codebase for version strings to ensure all are updated
- ALWAYS verify the gemspec file exists and is valid before building
- NEVER skip the git commit step
- ALWAYS push both commits AND tags to GitHub
- If RubyGems push fails, investigate the error before retrying
- Clean up the built .gem file after successful release

## Expected Output
When complete, report:
- Version number released
- All locations where version was updated
- GitHub repository updated (commit + tag)
- RubyGems package published
- Summary of changes included in this release
