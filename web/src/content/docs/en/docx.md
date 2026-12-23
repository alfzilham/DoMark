---
title: "DOCX"
description: "Word documents become structured Markdown."
group: formats
order: 7
---

## What is kept

- Headings from Word styles, estimated from font size and weight when styles are not used.
- Bold text and tables.
- Images, extracted to an assets folder.
- Bookmarked table of contents entries become Markdown links.

## Written as comments

Manual paragraph alignment and font size have no Markdown equivalent, so they are written as HTML comments.

## Tables inside tables

> **Note**
>
> Nested tables are flattened into text inside the cell.
