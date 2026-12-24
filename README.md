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
- `views/blog.haml`: blog landing page at `/blog`, ready for the first post.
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

## Static build and preview

```sh
bundle exec rake build
python3 -m http.server 9293 --bind 127.0.0.1 --directory _site
```

Open <http://localhost:9293>. The build renders all registered pages
without starting Sinatra's server, crawling links, or making external requests.
It copies all public assets, including PDFs, byte-for-byte into `_site/`.
The homepage becomes `index.html`; `/pubs` becomes `pubs/index.html`, alongside
existing `pubs/*.pdf` downloads. Other pages use the same directory-index layout.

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

## Hosting and future work

Deploy the contents of `_site/` (or extract `website.tgz`) to a static host that
serves directory indexes and redirects `/pubs` to `/pubs/`, likewise for other
page directories. Existing PDF URLs remain unchanged. The site assumes hosting
at the domain root, not beneath a path prefix. Python's preview server implements
the directory behavior locally; it is not a production server.

This work does not change production hosting or deploy the site. The application
still supports local Sinatra development, but generated output needs no Ruby
runtime on the host. The remaining page prose, legacy CSS/JavaScript, and visual
design can be migrated independently from the publication data and build process.
