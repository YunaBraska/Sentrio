---
layout: default
title: Privacy
description: How Sentrio handles data on your Mac.
---

<header class="page-heading">
  <p class="eyebrow">Privacy</p>
  <h1>Your desk setup stays on your Mac.</h1>
  <p>Sentrio has no account, advertising, analytics, crash reporting or YunaBraska data service.</p>
</header>

<section class="section">
  <h2>What Sentrio keeps</h2>
  <p>Sentrio reads device names, connection state, volume, transport type and available battery information provided by macOS. Device priorities, hidden devices, custom names and icons, volume memory, rules and app preferences are stored locally on your Mac.</p>
  <p>The optional live input meter reads only the current input level while Sentrio Settings is open. BusyLight rules use local microphone, camera, screen-recording and media-activity signals. Sentrio does not record, retain or transmit microphone audio, camera video, screen recordings or media content.</p>
  <p>On macOS 27 and later, the direct-download edition checks recent macOS capture events while BusyLight or its local API is enabled. Sentrio uses these events to derive the current screen-recording signal and does not store the underlying log entries.</p>
  <p>BusyLight event history is held in memory, limited to the latest 20 events and cleared when Sentrio quits. A settings backup is created only when you choose a destination.</p>
</section>

<section class="section">
  <h2>Network connections</h2>
  <p>Sentrio does not send product or usage data to YunaBraska. The direct-download edition checks the signed GitHub update feed. GitHub receives the normal connection metadata, such as your IP address, needed to serve that request. The App Store edition uses Apple's update service instead.</p>
  <p>If you enable the local BusyLight HTTP interface or connect a supported device, Sentrio communicates only with the device or endpoint you chose.</p>
</section>

<section class="section">
  <h2>Your choices</h2>
  <p>You can remove settings from Sentrio or uninstall the app at any time. For help, open an issue through <a href="{{ site.support }}">Sentrio support</a>. Do not include secrets or private device data in a public issue.</p>
  <p>Last updated: 28 November 2026.</p>
</section>
