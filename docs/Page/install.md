---
layout: default
title: Get Sentrio
planned_channels: [apple-store, setapp]
description: Install Sentrio from Homebrew or a signed direct macOS download.
---

<header class="page-heading">
  <p class="eyebrow">Get Sentrio</p>
  <h1>Install Sentrio on your Mac.</h1>
  <p>Sentrio supports macOS 13 and later. Choose Homebrew for a command-line install or download the signed application directly.</p>
</header>

<section id="homebrew" class="install-step">
  <h2>{% include distribution-icon.html channel="homebrew" %} Homebrew for macOS</h2>
  <pre><code>brew install --cask yunabraska/tap/sentrio</code></pre>
  <p>Can’t find the app? <a href="https://github.com/YunaBraska/homebrew-tap#homebrew-cannot-find-the-app">Check which package list Homebrew uses</a>.</p>
</section>

<section class="install-step">
  <h2>{% include distribution-icon.html channel="github" %} GitHub download</h2>
  <p>Download the DMG or ZIP from the latest release and move <code>Sentrio.app</code> to Applications. Direct releases are Developer ID signed and notarized. After installation, Sentrio can offer signed Sparkle updates.</p>
  <p><a class="button" href="https://github.com/YunaBraska/Sentrio/releases/latest">Download the latest release</a></p>
</section>

<section id="opendmg" class="install-step">
  <h2>{% include distribution-icon.html channel="opendmg" %} OpenDMG for macOS</h2>
  <p>Use OpenDMG on macOS 14 or later to install Sentrio from its official GitHub release.</p>
  <p><a class="button" href="{{ site.opendmg_url }}">View Sentrio on OpenDMG</a></p>
</section>

{% include distribution-plans.html %}
