---
layout: default
title: Links
metaDescription: "External links related to Southern Unionists."
---

{% for section in site.data.links %}
  <h2>{{ section.section }}</h2>
  <ul>
    {% for link in section.links %}
      <li>
        {% if link.url %}
          <a href="{{ link.url }}" target="_blank" rel="noopener">{{ link.title }} <i class="fa-solid fa-up-right-from-square ms-1" aria-hidden="true"></i></a>
        {% else %}
          {{ link.title }}{% endif %}
        {% if link.source %}
          ({{ link.source }})
        {% endif %}
      </li>
    {% endfor %}
  </ul>
{% endfor %}