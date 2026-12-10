# Supplementary website: insider vs outsider topics

A static page (no server): the 76-country divergence ranking; click a country for the topics
that lean insider and outsider and the words each side uses in them.

| File | What it is |
|---|---|
| `index.html` | the page (HTML, CSS and JS in one file) |
| `data.js` | generated data bundle; don't edit by hand |
| `topic_names.json` | names for the 30 topics of the 76-country fit, and which are non-content (`"artefact": true`) |
| `build_data.py` | builds `data.js` from notebook 3's export (`../stm_run/all/outputs/webpage_data/`) and `topic_names.json` |

**View it locally:** double-click `index.html` (no web server needed). Link to one country with `index.html#iran`.

**Update it** after editing `topic_names.json` or rerunning notebook 3 (`COUNTRY_MODE = 'all'`):

```
python website/build_data.py        # from perception-academia/
```

**Online copy:** https://emwithanm.github.io/insider-outsider-views/ (served from the private repo
`emwithanm/insider-outsider-views`, which holds only `index.html`, `data.js`, a short README and `.nojekyll`).
The repo is private, but the site is not access-controlled: anyone with the link can open it. The page carries a
`noindex` tag so search engines don't list it; delete that line in `index.html` once the paper is out.

To update it after changing the page or the data:

```
gh repo clone emwithanm/insider-outsider-views /tmp/iov
cp website/index.html website/data.js /tmp/iov/
cd /tmp/iov && git add -A && git commit -m "Update site" && git push
```

GitHub republishes within a minute or two.

Topic names are drafts written from each topic's top words; check them before publishing. Non-content topics are
hidden from the lists by default but still count in the divergence scores.
