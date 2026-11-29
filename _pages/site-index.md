---
layout: default
permalink: /site-index/
title: Site index
metaDescription: "Southern Unionists and site index."
sitemap: false
---

<h2 id="pages">Pages</h2>
<ul>
  {% for post in site.pages %}
    {% unless post.sitemap == false %}
      <li>
        <a href="{{ post.url | relative_url }}">{{ post.title }}</a>
        {% if post.url == "/people" %}
          <ul>
            {% assign items = site.data.people | sort: "name" %}
            {% for item in items %}
              <li><a href="{{ site.baseurl }}/people/{{ item.url }}">{{ item.name }}</a></li>
            {% endfor %}
          </ul>
        {% elsif post.url == "/books" %}
          <ul>
            {% assign items = site.data.books | sort: "name" %}
            {% for item in items %}
              <li><a href="{{ site.baseurl }}/books/{{ item.name | slugify }}">{{ item.name }}</a></li>
            {% endfor %}
          </ul>
        {% elsif post.url == "/units" %}
          <ul>
            {% assign items = site.data.units | sort: "name" %}
            {% for item in items %}
              <li><a href="{{ site.baseurl }}/units/{{ item.name | slugify }}">{{ item.name }}</a></li>
            {% endfor %}
          </ul>
        {% elsif post.url == "/events" %}
          <ul>
            {% assign items = site.data.events | sort: "start" %}
            {% for item in items %}
              <li><a href="{{ site.baseurl }}/events/{{ item.name | replace: "'", "-" | slugify }}">{{ item.name }}</a></li>
            {% endfor %}
          </ul>
        {% elsif post.url == "/glossary" %}
          <ul>
            {% assign items = site.data.glossary | sort: "name" %}
            {% for item in items %}
              <li><a href="{{ site.baseurl }}/{{ item.url }}">{{ item.name }}</a></li>
            {% endfor %}
          </ul>
        {% elsif post.url == "/gallery" %}
          <ul>
            {% assign items = site.data.photos | sort: "name" %}
            {% for item in items %}
              <li><a href="{{ site.baseurl }}/gallery/{{ item.url }}">{{ item.name }}</a></li>
            {% endfor %}
          </ul>
        {% endif %}
      </li>
    {% endunless %}
  {% endfor %}
</ul>