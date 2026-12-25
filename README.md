# John P. Dickerson's website

Personal and academic website built with Ruby, Sinatra, Haml, and BibTeX.
The existing Bootstrap styling, content, and public file URLs are preserved.

## Local development

Start the site with one command:

```sh
./bin/dev
```

Open <http://localhost:9292>. The launcher finds Ruby 3.4 (including the Homebrew
installation on your Mac), installs missing locked dependencies into
`vendor/bundle`, and starts the server. No shell configuration is required.
It also works from another directory:

```sh
~/develop/john-website/bin/dev
```

Stop with Ctrl-C. Refresh the browser after editing a Haml template or CSS;
restart the command after changing Ruby code or publication data. If port 9292
is already occupied, stop the old server or choose another port:

```sh
PORT=9294 ./bin/dev
```

For a fresh Mac, install Ruby first with `brew install ruby@3.4`. The project pins
Ruby **3.4.13** in `.ruby-version`; the launcher accepts Ruby 3.4 patch releases.
The server binds only to the local machine. No database, Node.js runtime, or
external citation service is required.

For the manual Bundler commands below, select Homebrew Ruby in your shell:

```sh
export PATH="$(brew --prefix ruby@3.4)/bin:$PATH"
bundle config set --local path vendor/bundle
```

## Checks

```sh
bundle exec rake test
```

The suite renders every page (including trailing-slash URLs), checks for nested
layouts and escaped citation markup, requests generated publication PDF links,
and verifies missing papers return 404. Static-build tests also compare rendered
pages and every copied asset, verify repeatability, and protect previous output
on rendering failures. GitHub Actions runs tests and a full build on pushes and PRs.

## Where things live

- `app.rb`: application settings, bibliography loading, and page routes.
- `config.ru`: Rack entry point for Puma or another Rack server.
- `helpers/bib_helpers.rb`: publication formatting and PDF links.
- `views/`: Haml pages and shared partials.
- `content/blog/*.md`: published Markdown posts with YAML front matter.
- `content/blog/drafts/*.md`: local drafts, ignored by Git and public builds.
- `lib/blog_content.rb`: blog metadata validation, Markdown rendering, and RSS.
- `views/blog.haml` and `views/blog_post.haml`: blog index and post layouts.
- `content/publications.yml`: ordered publication sections and year groupings.
- `lib/publication_content.rb`: validation of publication content.
- `lib/static_site.rb`: static renderer and asset copier.
- `public/files/dickerson.bib`: bibliography source; venue strings are expanded
  once when the application starts.
- `public/pubs/`: papers and other publication downloads. Preserve these URLs
  during future migrations.
- `public/`: other static assets, including the existing compiled CSS and JS.

The templates currently include trusted, repository-authored HTML strings, so
Haml escaping remains disabled for compatibility. Do not insert user-supplied
content without escaping it.

## Updating publications

1. Add or update the citation in `public/files/dickerson.bib`.
2. Add its exact BibTeX key under the section and quoted year in
   `content/publications.yml`. Sections and papers retain their listed order;
   years display newest first. Missing keys and duplicates within a section
   produce an error with the relevant section and key.
3. Optionally add a PDF in `public/pubs/`. Filenames use the lowercased BibTeX
   key with the colon removed: `Dickerson15:FutureMatch` becomes
   `dickerson15futurematch.pdf`. A download link appears when the file exists.
4. Run `bundle exec rake test` and `bundle exec rake build`.

## Writing blog posts

Posts are ordinary Markdown files; Codex is optional for editing and is not needed
by the build. See [the post template](docs/blog-post-template.md).

Start a local draft:

```sh
mkdir -p content/blog/drafts
cp docs/blog-post-template.md content/blog/drafts/2026-12-24-my-post.md
BLOG_PREVIEW=1 ./bin/dev
```

Stop an existing server before starting preview mode (or choose a different
`PORT`). Edit the metadata and Markdown, then open `/blog`. Changes appear on
refresh without restarting. Preview works only in the development environment.
Draft pages show a banner and send no-index/no-cache headers.

Each post requires `title`, a quoted `date` in `YYYY-MM-DD` format, `slug`,
`summary`, and a boolean `draft`. Keep the slug stable after publication: it
sets the URL `/blog/my-post/`, independently of the filename or date. The page
supplies the title, date, and author, so start the body with prose or `##` headings.
Markdown supports links, images, lists, tables, and fenced code; generated HTML
is sanitized to remove scripts, event handlers, and unsafe link protocols.

To publish, move the file from `content/blog/drafts/` into `content/blog/`, set
`draft: false`, and run the tests and build. The blog index lists published posts
newest first, and `/blog/feed.xml` supplies RSS summaries with absolute links.
Dates label and sort posts; they do not schedule publication. Commit the post
when ready to share it, then deploy the generated site as usual.

This repository is public: `draft: true` hides a post from the website, **not from
GitHub**. Keep private drafts in the Git-ignored `content/blog/drafts/` directory.
Files there stay drafts even if their flag is accidentally changed. Normal
builds always exclude drafts, including when `BLOG_PREVIEW=1` is set. The source
Markdown is never copied to `_site`.

Put public post images in `public/images/blog/my-post/` and reference them with
root-relative Markdown URLs, such as `![Description](/images/blog/my-post/chart.png)`.
For a large link preview on LinkedIn and X, add `social_image_alt` to the post's
front matter and export a PNG under 5 MB to `public/images/blog/<slug>/`.
The site prefers `social-2x.png` (2400 × 1254) and falls back to `social.png`
(1200 × 627). Export directly from the vector source for crisp lines.

Everything in `public/` is copied to deployment, so only place images there when
ready to share them. Keep unpublished assets outside `public/`.

## Static build and preview

```sh
bundle exec rake build
python3 -m http.server 9293 --bind 127.0.0.1 --directory _site
```

Open <http://localhost:9293>. The build renders all registered pages, published blog posts, and RSS
without starting Sinatra's server, crawling links, or making external requests.
It copies all public assets, including PDFs, byte-for-byte into `_site/`.
The homepage becomes `index.html`; `/pubs` becomes `pubs/index.html`, alongside
existing `pubs/*.pdf` downloads. Blog posts become `blog/<slug>/index.html`,
and the RSS feed is written to `blog/feed.xml`. Other pages use the same directory-index layout.

The generated folder has a `.website-generated` marker. A rebuild replaces it
only after every page renders successfully and removes stale output. The builder
refuses to replace an unmarked folder or a symlink. Do not edit files in `_site/`.

To package the site:

```sh
bash tar_website.sh
```

This builds the site and writes `website.tgz` in the repository, replacing the
previous archive. It no longer needs HTTrack or deletes a sibling backup folder.
Generated files and local dependency installations are ignored by Git.

## Deploying to DreamHost

Use your normal SSH account from your own terminal. Start by checking access and
previewing changes:

```sh
~/develop/john-website/bin/deploy --check
~/develop/john-website/bin/deploy --dry-run
```

Publish with one command:

```sh
~/develop/john-website/bin/deploy --publish
```

The default destination is `thespook_@jpdickerson.com:~/jpdickerson.com/`.
The command finds Ruby just like `bin/dev`, runs the tests, builds fresh static
output, packages `website.tgz`, uploads it to a private staging directory, saves
a complete backup of the live site, and updates the web directory with rsync.
It deploys your **current local files**, including uncommitted changes. Review
and commit changes first when you want GitHub to match the deployed content.

No server files are changed by `--check` or `--dry-run`. Publishing removes
obsolete public files, but preserves top-level hidden files and directories such
as `.htaccess` and `.well-known`. Keep any server-only configuration there;
ordinary files in the web directory are managed by the deployment. Backups and
uploaded archives live outside the web root under
`~/.website-deploy/jpdickerson.com/`. No Ruby installation is needed on DreamHost.

Each successful deployment prints its backup ID. To undo it:

```sh
~/develop/john-website/bin/deploy --rollback BACKUP_ID
```

Replace `BACKUP_ID` with the printed value. Rollback also saves the current site
first, and preserves the current top-level hidden configuration. Backups are
never automatically deleted; allow disk space for a full backup and staged copy.
They can be found at `~/.website-deploy/jpdickerson.com/backups/BACKUP_ID/files/`;
a sibling `ready` file marks a complete backup.

Transfers use SSH with strict host-key checking, your existing SSH configuration,
and your key or a password prompt in your terminal. No credentials are stored
in this repo, and GitHub Actions gets no deployment access. For a first connection,
use `ssh thespook_@jpdickerson.com` and verify the server fingerprint before trusting
it. To select a particular key:

```sh
DEPLOY_IDENTITY_FILE=~/.ssh/your_key ~/develop/john-website/bin/deploy --check
```

Optional `DEPLOY_HOST` changes the SSH destination; `DEPLOY_DIR` changes the single
web directory name under the SSH account's home. `DEPLOY_BATCH=1` disables password
prompts. A symlink web root is refused, and the existing site must have `index.html`
so a wrong or empty directory cannot silently become the target.

Updates delay file replacements and delete obsolete files last, but the whole
site is not switched atomically. A failed rsync triggers a restore from the
backup. If the SSH session or server stops mid-deployment, use the printed backup
ID to roll back after reconnecting. An abandoned lock at
`~/.website-deploy/jpdickerson.com/lock` may need to be removed **after verifying
no deployment is still running**. Failed staging directories remain available
for diagnosis. This command replaces the manual delete-and-extract workflow;
there is no need to delete the live web directory yourself.

## Hosting and future work

Deploy the contents of `_site/` (or extract `website.tgz`) to a static host that
serves directory indexes and redirects `/pubs` to `/pubs/`, likewise for other
page directories. Existing PDF URLs remain unchanged. The site assumes hosting
at the domain root, not beneath a path prefix. Python's preview server implements
the directory behavior locally; it is not a production server.

The application still supports local Sinatra development, but generated output needs no Ruby
runtime on the host. The remaining page prose, legacy CSS/JavaScript, and visual
design can be migrated independently from the publication data and build process.
