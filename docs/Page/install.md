---
layout: default
title: Download Sentrio
description: Get Sentrio for macOS.
---

<header class="page-heading">
  <h1>Download Sentrio</h1>
  <div class="actions">
    <a class="button" href="{{ site.repository }}/releases/latest">{% include distribution-icon.html channel="github" %} GitHub</a>
    <a id="opendmg" class="button secondary" href="{{ site.opendmg_url }}">{% include distribution-icon.html channel="opendmg" %} OpenDMG</a>
  </div>
</header>

<section class="install-step" id="homebrew">
  <h2>{% include distribution-icon.html channel="homebrew" %} Homebrew <small>macOS 13+</small></h2>
  <pre><code>brew install --cask yunabraska/tap/sentrio</code></pre>
  <details>
    <summary>Homebrew not working? Fix an old tap or formula</summary>
    <p>Use <code>--cask</code> on Mac, not <code>--formula</code>. Check your tap:</p>
    <pre><code>brew tap-info yunabraska/tap</code></pre>
    <p><strong>From</strong> points to an old folder? Switch to the <a href="https://github.com/YunaBraska/homebrew-tap">public tap</a> below. Already using it? Run only <code>brew update</code>.</p>
    <pre><code>brew tap --custom-remote yunabraska/tap https://github.com/YunaBraska/homebrew-tap.git
brew update</code></pre>
    <p>Untrusted tap? If you trust this app, allow just its cask:</p>
    <pre><code>brew trust --cask yunabraska/tap/sentrio</code></pre>
    <p>Retry the install command above.</p>
  </details>
</section>
