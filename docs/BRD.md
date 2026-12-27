# Business Requirements Document: Tariff Support Assistant (RAG)

| | |
|---|---|
| **Author** | Boominathan R M |
| **Version** | 2.0, portfolio edition |
| **Author's role in the original** | Built the assistant in n8n: connected the systems, loaded the knowledge and delivered the result to Zendesk |
| **Status** | Original assistant went live. This document and repository are a rebuild |
| **Related files** | `README.md`, `n8n/`, `supabase/setup.sql`, `rag.py`, `report.html` |

This document was written for a portfolio. It is not a former employer's document, and it names no company or customer. Every requirement carries one of three tags so that the original work is never mixed with the rebuild:

- **Live:** part of the original assistant
- **Demo:** built and tested in this repository
- **Proposed:** recommended for a production version, not built

## 1. Executive summary

Tariff support needs deep knowledge. Agents spent hours on a ticket, checked with their team lead and searched for older tickets and documents. Each ticket needs three answers: what the real problem is, how a similar one was solved, and whether the customer's contract includes this support. The information sits in old Zendesk tickets, Jira tickets, Confluence pages, selected Google Drive documents and contract records.

The assistant uses retrieval-augmented generation (RAG). It turns this knowledge into vectors, stores them in Supabase, finds the closest matches for a ticket and asks Gemini to answer from them. The result is an internal note in Zendesk for the agent.

**Outcome of the original:** it went live for the tariff product, about 200 tickets a month. Agents had a past solution as a reference, complex tickets became easier to handle, and knowledge transfer (KT) for the team took less time. These outcomes are the author's observations. No measured figures are available.

## 2. Context

### 2.1 Stakeholders

| Stakeholder | Need |
|---|---|
| Tariff support agent | One short note with the problem, the past solution and the contract position |
| Team lead | Fewer questions from agents about problems that were already solved |
| New agent | A shorter path to handling tariff tickets alone |
| Account manager | Early notice when a request is outside the contract |
| Customer | A correct answer, sooner |

### 2.2 Current process and where it falls short

![Current process: a support agent asks the team lead and searches older tickets, documents and the contract before replying](images/current-process.png)

| Limitation | Effect |
|---|---|
| 1. Tariff knowledge is complex | An agent can spend hours understanding one ticket |
| 2. Agents depend on the team lead | The lead's time goes into repeat questions, and tickets wait |
| 3. Older tickets and documents are hard to find | The same problem may be investigated again |
| 4. New agents need long knowledge transfer (KT) | It takes time before they can work alone |

The contract is also checked separately, so work may start on a request that the plan does not include.

### 2.3 Problem statement

> The answer to a tariff ticket often exists already, but it is spread across tickets, documents, contracts and the team lead's memory. Keyword search misses it when the customer describes the problem in different words.

## 3. Goals and non-goals

| Goal | Metric | Original result | Target for next version |
|---|---|---|---|
| Find the right past solution | Right past ticket in the top 3 | Not available | 85% *(proposed)* |
| Give answers that can be trusted | Notes with a correct source | Not available | 95% *(proposed)* |
| Reduce KT time | Weeks until a new agent works alone | Reduced, not quantified | 25% lower than a recorded baseline *(proposed)* |
| Reduce dependence on the lead | Questions to the lead for each 100 tickets | Reduced, not quantified | 50% lower than a recorded baseline *(proposed)* |
| Save agent time | Minutes from opening a ticket to the first useful answer | Not available | 30% lower than a timed baseline *(proposed)* |
| Cover the tariff queue | Tickets processed a month | About 200 in scope | All tariff tickets *(proposed)* |

**Non-goals:** replying to the customer, changing a tariff, approving work outside a contract, and answering tickets for other products.

## 4. User stories

| ID | As a | I want to | So that |
|---|---|---|---|
| US-1 | Support agent | see the real problem in one line | I understand a long ticket quickly |
| US-2 | Support agent | see what solved a similar ticket | I do not start from zero |
| US-3 | Support agent | see the source of each suggestion | I can check it before I reply |
| US-4 | Support agent | know the contract and if support is included | I set the right expectation |
| US-5 | New agent | learn from past solutions while working | I need less KT and fewer questions to my lead |
| US-6 | Team lead | reload the knowledge when a document changes | the assistant does not use old information |

## 5. Functional requirements

| ID | Requirement | Acceptance criteria | Priority | Status |
|---|---|---|---|---|
| FR-1 | Load Zendesk comments, Jira tickets, Confluence pages, selected Drive documents and contract information | Each item is stored with its source | Must | Live. Demo uses made-up items |
| FR-2 | Create vectors with Gemini and store them in Supabase | Every chunk has one vector | Must | Live |
| FR-3 | Initiate the load manually | It runs only when a person starts it | Must | Live |
| FR-4 | Find knowledge that is similar to the ticket | Results are ordered by similarity | Must | Live |
| FR-5 | Write an internal note in Zendesk | Only agents can see it | Must | Live. Switched off in the demo |
| FR-6 | Show requester, real problem, past solution, contract and support position | All five are in the note | Must | Live |
| FR-7 | Reload without duplicates | The number of rows is the same after a second load | Must | Demo |
| FR-8 | Show the source of every solution | A solution without a valid source is removed | Must | Demo |
| FR-9 | Say so when nothing similar is found | The note asks the agent to check by hand | Must | Demo |
| FR-10 | Check the contract with an exact lookup and fixed rules | The result does not depend on the AI | Must | Demo |
| FR-11 | Let the agent mark a note as useful or not | The rating is stored with the ticket | Should | Proposed |
| FR-12 | Reload changed documents every night | A changed page is searchable the next day | Should | Proposed |

## 6. Non-functional requirements

| ID | Area | Requirement | Status |
|---|---|---|---|
| NFR-1 | Security | Tables have no public access. Keys stay in n8n credentials | Demo |
| NFR-2 | Privacy | Names, emails and phone numbers are removed before text is stored | Proposed |
| NFR-3 | Customer separation | A contract is read by customer ID only, never by similarity | Demo |
| NFR-4 | Prompt safety | Text in a ticket or document is treated as data, not as an instruction | Demo |
| NFR-5 | Reliability | A failed Gemini call still gives a safe note without a solution | Demo |

## 7. Solution design

### 7.1 Architecture

![Solution architecture in two flows. A: knowledge is split, turned into vectors by Gemini and stored in Supabase. B: a ticket is compared with it, Gemini writes an answer, two fixed checks run and a Zendesk internal note is added](images/solution-architecture.png)

Two n8n workflows run flows A and B. Parts marked "Added in rebuild" were not in the original. Supabase stores the vectors in a Postgres column through the pgvector extension. In the original, contract information was loaded with the other knowledge. In the demo it has its own table and an exact check between Gemini and the internal note, for the reasons in section 7.4.

The same design in the n8n AI Agent layout:

![The assistant as an n8n AI Agent, with Gemini and the Supabase vector store attached](images/n8n-agent-view.png)

This is a simplified view. In the demo workflow, the search, the Gemini call and the note are separate steps, so that each one can be tested.

### 7.2 Loading the knowledge

| Step | Detail |
|---|---|
| Collect | Each document section and each solved ticket is one item |
| Split | Long text is cut into chunks of up to 1,500 characters with an overlap of 150 |
| Label | Reference, type, source, title and request type are kept as metadata |
| Create vectors | `gemini-embedding-001`, 3,072 numbers for each chunk |
| Store | Supabase table `documents`, using the pgvector extension |

### 7.3 Answering a ticket

1. Read the ticket and find the contract by customer ID.
2. Turn the subject and description into a vector and get the 12 closest chunks by cosine similarity.
3. Drop chunks below the minimum similarity. Keep up to three past tickets and two documents.
4. Ask Gemini for the problem, solution, request type and source IDs in a fixed format.
5. Remove any source ID that was not in the search result. With no valid source, remove the solution.
6. Apply the contract rules and write the internal note.

### 7.4 Contract check

| Request type | Basic | Plus | Premium |
|---|---|---|---|
| Question | Included | Included | Included |
| Correction | Included | Included | Included |
| Addition of a tariff | Not included | Included | Included |
| Custom modelling | Not included | Not included | Included |

The plans and rules are made up for the demo. An expired contract, an unknown customer or an unclear request always goes to a person.

A similarity search can return the contract of a different customer with a similar text. An exact lookup cannot, so contracts are kept out of the vector search.

### 7.5 Demo screen

![Demo screen: ticket fields on the left, the conversation with the internal note in the middle and the steps behind the note on the right](images/demo.png)

The screen follows the Zendesk agent layout. It shows each ticket as it arrived and with the note, the similarity of every source found, and the contract rule that was applied. A Play button shows the steps one at a time. The page is a demo and is not connected to Zendesk.

### 7.6 Data model

| Table | Columns |
|---|---|
| `documents` | id, content, metadata, embedding |
| `contracts` | customer_id, customer, plan, end_date |

## 8. Failure handling

| Situation | Behaviour | Status |
|---|---|---|
| Nothing similar is found | The note says so and gives no solution | Demo |
| Gemini names a source that does not exist | The source is removed, and the solution too if no valid source is left | Demo |
| Gemini does not answer | Retry, then write a note without a solution | Demo |
| The customer is not in the contract table | The note asks the agent to confirm the customer | Demo |
| A document is out of date | Reload manually. Nightly reload is proposed | Demo, proposed |

## 9. Test results

All data is synthetic. These results describe the demo, not the original assistant.

| Test | Result |
|---|---|
| Word search, 20 tickets with wording similar to a past ticket | 20 of 20 right past ticket first |
| Word search, 10 tickets with different wording | 2 of 10 right first, 5 of 10 in the top 3 |
| Demo page against the Python version, all 30 internal notes | 30 of 30 identical |
| Contract result, all 30 tickets | 30 of 30 correct. In 4 of these the request type was wrong, but the result was the same |
| Both n8n workflows, run in n8n with a Postgres and pgvector test database | Passed. 40 chunks after the first load and 40 after the second |
| Notes from n8n for five cases: included, not included, ended, unknown customer, nothing similar | Passed |
| Gemini | Simulated replies only. Not tested with a real key |
| Zendesk, Jira, Confluence and Google Drive steps | Included but switched off. Not tested |

The first 20 tickets are easy, as they share words with the knowledge base. The other 10 show the limit of word search and the reason for using vectors. The same 30 tickets should be run with real Gemini vectors before any claim about their accuracy.

## 10. Rollout plan

*(proposed)*

1. **Prepare:** choose documents with the tariff team and remove personal details.
2. **Measure:** run 50 solved tickets and check if the right past ticket is in the top 3.
3. **Pilot:** post internal notes for one team for a month and collect ratings.
4. **Extend:** add other products only when the targets are met.

## 11. Risks

| Risk | Impact | Mitigation |
|---|---|---|
| A wrong answer looks convincing | High | Show sources, label it as a suggestion, agent checks first |
| Old documents give old answers | High | Reload process, owner and date for each document |
| Personal data is stored in vectors | High | Clean the text first, limit access, retention rule |
| Contract information reaches the wrong customer | High | Internal note only, exact lookup |
| A ticket tries to instruct the AI | Medium | Fixed output format, source check, no automatic reply |

## 12. Assumptions and open questions

**Assumptions**

- A minimum similarity of 0.6 is a starting point and needs tuning with real tickets.

**Open questions**

1. Who owns each document and approves changes?
2. How long should ticket text stay in the vector store?
3. Should an agent's correction be added to the knowledge automatically?
