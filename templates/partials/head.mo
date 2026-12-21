<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light dark">
<meta http-equiv="Content-Security-Policy" content="default-src 'self'; img-src 'self' https:; media-src https:; script-src 'self'; style-src 'self'; object-src 'none'; base-uri 'none'; form-action 'none'">
<title>{{PAGE_TITLE}}</title>
<meta name="description" content="{{PAGE_DESCRIPTION}}">
<link rel="icon" href="{{ROOT}}favicon.svg" type="image/svg+xml">
<link rel="stylesheet" href="{{ROOT}}style.css">
</head>
<body>
<a class="skip" href="#main">Skip to content</a>
<header class="site-header">
<div class="wrap header-inner">
<a class="brand" href="{{HOME_URL}}" aria-label="bpm home">
{{> logo.mo}}
<span class="wordmark">bpm</span>
</a>
<nav aria-label="Main">
<ul>
<li><a href="{{ROOT}}docs/"{{NAV_DOCS_CURRENT}}>Docs</a></li>
<li><a href="{{ROOT}}packages/"{{NAV_PACKAGES_CURRENT}}>Packages</a></li>
<li><a href="https://github.com/bpm-rocks/bpm">GitHub</a></li>
</ul>
</nav>
</div>
</header>
