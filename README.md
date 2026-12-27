# Tariff Support Assistant (RAG)

Retrieval-augmented generation for support tickets, built on n8n, Gemini, Supabase and Zendesk.

> **Provenance.** I built the original assistant in n8n for a tariff support team. It went live and covered about 200 tickets a month. This repository is a rebuild with synthetic data. It contains no employer code, data or names.

| | |
|---|---|
| **Problem** | Tariff tickets took hours. Agents relied on their team lead and searched older tickets and documents |
| **Approach** | Search by meaning, answer only from the sources found, check the contract with fixed rules |
| **Result in the original** | Past solutions as a reference, easier complex tickets and less KT time. Observed, not measured |
| **Output** | A Zendesk internal note with the problem, past solution, sources, contract and support position |
| **Full specification** | [Business Requirements Document](docs/BRD.md) |

![Demo screen](docs/images/demo.png)

**Try it:** download `report.html` and open it in a browser. Click **Play** to see how a note is made, or **New ticket** to write your own. No setup is needed. The layout follows Zendesk, but the page is not made by or linked to Zendesk.

## The problem in one picture

![Current process and where it falls short](docs/images/current-process.png)

## Architecture

![Solution architecture](docs/images/solution-architecture.png)

Two n8n workflows run A and B. Parts marked "Added in rebuild" were not in the original.

<details><summary>The same design in the n8n AI Agent layout</summary>

![n8n AI Agent view](docs/images/n8n-agent-view.png)

This is a simplified view. In the demo workflow, search, the Gemini call and the note are separate steps.

</details>

## Design decisions

| Decision | Alternative | Why |
|---|---|---|
| RAG | Fine-tuning a model | Documents change often. Reloading is quicker than retraining, and each answer has a source |
| Vector search | Keyword search | Customers describe the same problem in different words. See the evaluation below |
| Supabase with pgvector | A separate vector database | Vectors, labels and contracts stay in one Postgres database |
| Exact contract lookup | Contracts in the vector search | Similar text could return another customer's contract |
| Fixed rules for support | Let the model decide | The result is predictable and easy to audit |
| Remove solutions without a valid source | Trust the model | The agent never sees an answer that nobody can check |
| Internal note | Automatic reply | A person stays responsible for what the customer reads |

## Evaluation

30 synthetic tickets, using the free word search.

| Test tickets | Right past ticket first | In the top 3 |
|---|---|---|
| Wording similar to a past ticket | 20 of 20 | 20 of 20 |
| Different wording, same problem | 2 of 10 | 5 of 10 |

The second row is the reason for vectors. "Panels made it worse" and "exported energy was sent as positive usage" share almost no words. The Gemini mode runs the same 30 tickets, but has only been tested with simulated replies, so no accuracy is claimed for it.

## Run it

**Free mode:** install Python, then run `python rag.py`. It has no extra packages. On Windows you can double-click `run.bat`.

**Gemini mode:** set the `GEMINI_API_KEY` environment variable and run the same command.

**n8n and Supabase**

1. In Supabase, open the SQL editor and run `supabase/setup.sql`.
2. In n8n, import both files from the `n8n` folder.
3. Add your Supabase service key and Gemini key under **Credentials**, then select them in the steps.
4. Run workflow 1 to load the knowledge, then workflow 2 to answer the sample ticket.

The Zendesk, Jira, Confluence and Google Drive steps are included but switched off.

## Repository map

| Path | Purpose |
|---|---|
| `n8n/1-load-knowledge.json` | Creates vectors and stores them in Supabase |
| `n8n/2-answer-ticket.json` | Searches, asks Gemini, checks the contract and writes the note |
| `supabase/setup.sql` | Tables, search function and access rules |
| `rag.py`, `template.html` | The same logic in Python, the test run and the demo page |
| `knowledge/`, `data/` | Made-up documents, past tickets, contracts and test tickets |

## Limitations and next steps

1. Test with real Gemini vectors and tune the minimum similarity
2. Remove personal details before text is stored
3. Reload changed documents every night
4. Collect agent ratings and use them as a test set
