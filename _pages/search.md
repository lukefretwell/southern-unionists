---
layout: article
title: Search
permalink: /search/
metaDescription: "Search the Southern Unionists site for people, places, surnames, units, events, photos, books and glossary terms."
hideLead: true
sitemap: false
---
{% capture search_browse %}<p>Browse <a href="{{ site.baseurl }}/people/">people</a>, <a href="{{ site.baseurl }}/places/">places</a> or the <a href="{{ site.baseurl }}/site-index/">site index</a> instead.</p>{% endcapture %}
{% include site-search.html mode="page" empty=search_browse %}
