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
  <p>Install the Sentrio cask by its full name.</p>
  <pre><code>brew install --cask yunabraska/tap/sentrio</code></pre>
</section>

<section class="install-step">
  <h2>{% include distribution-icon.html channel="github" %} GitHub download</h2>
  <p>Download the DMG or ZIP from the latest release and move <code>Sentrio.app</code> to Applications. Direct releases are Developer ID signed and notarized. After installation, Sentrio can offer signed Sparkle updates.</p>
  <p><a class="button" href="https://github.com/YunaBraska/Sentrio/releases/latest">Download the latest release</a></p>
</section>

<section id="opendmg" class="install-step">
  <h2>{% include distribution-icon.html channel="opendmg" %} OpenDMG for macOS</h2>
  <p>On macOS 14 or later, open OpenDMG, search for <strong>Sentrio</strong>, and choose Get. OpenDMG installs the published GitHub release.</p>
  <p><a class="button" href="https://opendmg.app/#get">Get OpenDMG</a></p>
</section>

{% include distribution-plans.html %}
