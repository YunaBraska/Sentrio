---
layout: default
title: Microphone and speaker priorities for Mac
description: Set separate priorities for your Mac’s microphones and speakers. Sentrio switches to your preferred available devices when you connect or disconnect them.
---

<section class="hero">
  <div class="hero-copy">
    <p class="eyebrow">Microphones and speakers on Mac</p>
    <h1>Hear the call through your AirPods. Keep using your desk microphone.</h1>
    <p class="lead">Rank your microphones and output devices separately. Leave Slack, Teams and other apps on the system default. When you connect or disconnect a device, Sentrio selects the highest-ranked available input and output.</p>
    <p class="actions"><a class="button" href="install.html">Get Sentrio</a><a class="button secondary" href="documentation.html">Read the documentation</a></p>
  </div>
  <figure class="hero-art">
    <img src="{{ '/assets/help/preferences-output.png' | relative_url }}" alt="Sentrio output preferences with prioritized devices and saved volume levels">
    <figcaption>Make a preferred device and its volume the normal state, not a daily adjustment.</figcaption>
  </figure>
</section>

<section class="section">
  <h2>What happens when a device connects or disconnects?</h2>
  <p class="section-intro">Put your desk microphone above your headset microphone. When you unplug the desk microphone, Sentrio moves to the next available one. Your speaker preference stays separate.</p>
  <div class="feature-grid">
    <article class="feature"><h3>Choose your preferred devices</h3><p>Rank microphones and speakers once. Sentrio selects the best available device instead of leaving the decision to chance.</p></article>
    <article class="feature"><h3>Restore the right levels</h3><p>Keep separate output and input volumes for each device. Direct builds can also restore the macOS alert volume.</p></article>
    <article class="feature"><h3>Optional: show when you’re busy</h3><p>Connect a USB BusyLight to show when your microphone or camera is in use. You don’t need a light to use Sentrio’s audio settings.</p></article>
  </div>
</section>

<section class="section">
  <h2>Check which devices are in use.</h2>
  <p class="section-intro">Open the menu bar to see the current input and output. Open Settings to change their priority order.</p>
  <div class="screenshot-grid">
    <figure><img src="https://raw.githubusercontent.com/YunaBraska/Sentrio/main/docs/screenshots/generated/bar_menu.png" alt="Sentrio menu bar panel showing connected audio devices"><figcaption>Current devices, levels and routing at a glance.</figcaption></figure>
    <figure><img src="{{ '/assets/help/preferences-busy-light.png' | relative_url }}" alt="Sentrio BusyLight preferences"><figcaption>BusyLight rules and integrations stay in one place.</figcaption></figure>
  </div>
</section>

<section class="section">
  <h2>Get Sentrio your way.</h2>
  <p class="section-intro">Sentrio supports macOS 13 and later. Direct builds are Developer ID signed, notarized and can offer in-app updates.</p>
  <div class="install-options">
    <article class="install-option"><h3>{% include distribution-icon.html channel="opendmg" %} OpenDMG</h3><p>Install the Mac app from its published GitHub release.</p><a href="{{ site.opendmg_url }}">View Sentrio on OpenDMG</a></article>
    <article class="install-option"><h3>{% include distribution-icon.html channel="homebrew" %} Homebrew</h3><p>Install the macOS cask from the YunaBraska tap.</p><a href="install.html#homebrew">Install with Homebrew</a></article>
    <article class="install-option"><h3>{% include distribution-icon.html channel="github" %} GitHub download</h3><p>Choose the latest DMG or ZIP when you prefer a direct installation.</p><a href="https://github.com/YunaBraska/Sentrio/releases/latest">Download Sentrio</a></article>
  </div>
  <p><a href="install.html#planned-distribution">Planned distribution</a></p>
</section>
