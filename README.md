# marrowvein-site

Static site for https://marrowvein.com (GitHub Pages, served from the `gh-pages` branch).

## Rebuilding the social card (assets/og-image.jpg)

The 1200x630 card used for `og:image` and `twitter:image` is generated, not hand-edited. On Windows run:

    powershell -NoProfile -ExecutionPolicy Bypass -File tools\build-og-image.ps1

`tools/og-image.html` is rendered by headless Edge or Chrome (no extra installs) using the live site styles, the Marrowvein
wordmark SVG and the treeline SVG, then saved as a JPEG with System.Drawing. Every input is our own original work.
