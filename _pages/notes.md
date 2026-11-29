---
layout: default
title: Notes
metaDescription: "All notes and facts collected across Southern Unionists, with links back to where each one is hosted."
---

<div class="row row-cols-1 row-cols-md-3 card-group">
  {% for post in site.pages %}
    {% for fact in post.facts %}
      {% assign note_url = site.baseurl | append: post.url %}
      {% include notes-card.html fact=fact url=note_url title=post.title %}
    {% endfor %}
  {% endfor %}
  {% for unit in site.data.units %}
    {% for fact in unit.facts %}
      {% assign unit_slug = unit.name | slugify %}
      {% assign note_url = site.baseurl | append: "/units/" | append: unit_slug %}
      {% include notes-card.html fact=fact url=note_url title=unit.name %}
    {% endfor %}
  {% endfor %}
  {% for person in site.data.people %}
    {% for note in person.notes %}
      {% assign note_url = site.baseurl | append: "/people/" | append: person.url %}
      {% include notes-card.html fact=note.note url=note_url title=person.name %}
    {% endfor %}
  {% endfor %}
  {% for term in site.data.glossary %}
    {% for fact in term.facts %}
      {% assign note_url = site.baseurl | append: "/" | append: term.url %}
      {% include notes-card.html fact=fact url=note_url title=term.name %}
    {% endfor %}
  {% endfor %}
</div>
