# John P. Dickerson's website

Personal and academic website built with Ruby, Sinatra, Haml, and BibTeX.
The existing Bootstrap styling, content, and public file URLs are preserved.

## Local development

Use Ruby **3.4.13** (also recorded in `.ruby-version`). On macOS:

```sh
brew install ruby@3.4
export PATH="$(brew --prefix ruby@3.4)/bin:$PATH"
```

From this repository:

```sh
bundle config set --local path vendor/bundle
bundle install
bundle exec rake rundev
```

Open <http://localhost:9292>. Stop with Ctrl-C and restart after code changes.
The server binds only to the local machine. No database, Node.js runtime, or
external citation service is required.

## Checks

```sh
bundle exec rake test
```

The suite renders every page (including trailing-slash URLs), checks for nested
layouts and escaped citation markup, requests generated publication PDF links,
and verifies missing papers return 404. GitHub Actions runs it on pushes and PRs.

## Where things live

- `app.rb`: application settings, bibliography loading, and page routes.
- `config.ru`: Rack entry point for Puma or another Rack server.
- `helpers/bib_helpers.rb`: publication formatting and PDF links.
- `views/`: Haml pages and shared partials. Publication groupings are currently
  maintained in `views/publications.haml`.
- `public/files/dickerson.bib`: bibliography source; venue strings are expanded
  once when the application starts.
- `public/pubs/`: papers and other publication downloads. Preserve these URLs
  during future migrations.
- `public/`: other static assets, including the existing compiled CSS and JS.

The templates currently include trusted, repository-authored HTML strings, so
Haml escaping remains disabled for compatibility. Do not insert user-supplied
content without escaping it.

## Deployment and future work

This cleanup establishes a runnable and tested baseline; it does not change
production hosting or deploy the site. The legacy `tar_website.sh` crawler is
still present for reference. It requires HTTrack and a running local server,
and deletes/recreates `../website_backup`; it is not part of the test workflow.

Next steps are to separate content from templates and replace the crawler with
a deterministic static build. A later design or framework migration can use
the page and download checks to preserve existing URLs.
