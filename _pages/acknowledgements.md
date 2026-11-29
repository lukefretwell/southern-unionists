---
layout: default
title: Acknowledgements
metaDescription: "Thank you to the following whose work helps make this project possible."
---

{% for section in site.data.acknowledgements %}
  <h2 id="{{ section.section | slugify }}">{{ section.section }}</h2>
  <ul>
    {% for acknowledgement in section.acknowledgements %}
      <li>
        {% if acknowledgement.url %}
          <a href="{{ acknowledgement.url }}" target="_blank" rel="noopener">{{ acknowledgement.name }}</a>
        {% else %}
          {{ acknowledgement.name }}{% endif %}
        {% if acknowledgement.why %}
          : {{ acknowledgement.why }}{% endif %}
      </li>
    {% endfor %}
  </ul>
{% endfor %}