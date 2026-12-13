---
layout: default
title: Notes
metaDescription: "All notes and facts collected across Southern Unionists, with links back to where each one is hosted."
---

{% comment %} Every note on the site, grouped under the page it comes from. {% endcomment %}
{% for post in site.pages %}
{% if post.facts.size > 0 and post.path contains "_pages/" %}
<h2 id="{{ post.title | slugify }}"><a href="{{ site.baseurl }}{{ post.url }}">{{ post.title }}</a></h2>
<ul>{% for fact in post.facts %}<li>{{ fact }}</li>{% endfor %}</ul>
{% endif %}
{% endfor %}
{% for unit in site.data.units %}
{% if unit.facts.size > 0 %}
<h2 id="{{ unit.name | slugify }}"><a href="{{ site.baseurl }}/units/{{ unit.url }}/">{{ unit.name }}</a></h2>
<ul>{% for fact in unit.facts %}<li>{{ fact }}</li>{% endfor %}</ul>
{% endif %}
{% endfor %}
{% for person in site.data.people %}
{% if person.notes.size > 0 %}
<h2 id="{{ person.url }}"><a href="{{ site.baseurl }}/people/{{ person.url }}/">{{ person.name }}</a></h2>
<ul>{% for note in person.notes %}<li>{{ note.note }}</li>{% endfor %}</ul>
{% endif %}
{% endfor %}
{% for term in site.data.glossary %}
{% if term.facts.size > 0 %}
<h2 id="{{ term.url }}"><a href="{{ site.baseurl }}/{{ term.url }}/">{{ term.name }}</a></h2>
<ul>{% for fact in term.facts %}<li>{{ fact }}</li>{% endfor %}</ul>
{% endif %}
{% endfor %}
