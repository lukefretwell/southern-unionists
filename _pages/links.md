---
layout: default
title: Links
metaDescription: "External links related to Southern Unionists."
---

{% for section in site.data.links %}
  <h2 id="{{ section.section | slugify }}">{{ section.section }}</h2>
  <ul>
    {% for link in section.links %}
      <li>
        {% if link.url %}
          <a href="{{ link.url }}" target="_blank" rel="noopener">{{ link.title }}</a>
        {% else %}
          {{ link.title }}{% endif %}
        {% if link.source %}
          ({{ link.source }})
        {% endif %}
      </li>
    {% endfor %}
  </ul>
{% endfor %}