---
layout: full
title: "People"
metaDescription: "Humans of the Southern Union, including the full roster of the 1st Alabama Cavalry Regiment."
---

<h2 id="featured" class="mb-3">Featured</h2>

{% include people.html heading="h3" %}

{% assign meta = site.data.roster_meta %}
{% if meta %}
<div class="border-top mt-4 pt-4">
  <h2 id="roster">1st Alabama Cavalry roster</h2>
  <p>{{ meta.total }} soldiers, {{ meta.with_photos }} with a photo or record scan. Each name links to a page with the soldier's roster entry, service record and research links.</p>
  <p class="small text-body-secondary">{{ meta.scope }} {{ meta.flagged }} records are flagged for a possible scanning error.</p>
  {% include roster-table.html %}
</div>
{% endif %}
