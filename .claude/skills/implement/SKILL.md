---
name: implement
description: "Implement a piece of work based on a spec or set of tickets."
disable-model-invocation: true
---

Implement the work described by the user in the spec or tickets.

If the user passes a ticket reference, fetch it (and its spec, if any) from the issue tracker and state its title before starting. If the reference is ambiguous, ask.

Call the Skill tool with "mattpocock-skills:tdd" before you edit any file, every time. The function and tests named in the ticket are the pre-agreed seams.

Commit any unfinished work in the files you will change. Then build one test at a time: add one test, see it fail, write only the code it needs, see it pass, commit. If a new test passes before you write any code, break the code it checks on purpose, see the test fail, and put the code back. List these tests in the report.

Run the full test suite once at the end.

Then call the Skill tool with "mattpocock-skills:code-review" to review all commits made in this session. Commit any fixes on top. When you fix findings, new behaviour starts with a failing test, as above. Before citing a source, check docs/references.md; reuse what's there and add what you newly verify. Never name a source you have not opened. Write "source missing" and tell me instead. Do not push.

Finish with a report in the chat, not a summary. Call the Skill tool with "mattpocock-skills:pr" and write its three sections. Then go through every review finding in plain words, without code: what was wrong, what you did about it and why, or why you left it. Then add "How it works", written for someone new to the topic: what was built and what each part does, why it was done this way and not another, and one example you have run yourself, where you change a number and explain the result. After that add "Changed after review": the exact output of `git diff <last reviewed commit>..HEAD`.

If I ask for another review, run it again on all commits of the task, including the fixes. List the findings in the same plain words, with your recommendation for each, and stop. Fix them only when I say so, then write the report again.
