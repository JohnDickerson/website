---
title: "2027: The Year AI Becomes a Team Sport"
date: "2026-12-24"
slug: "predictions-for-2027"
summary: "In 2027, the hard part of AI at work moves from the agents to the teams of people using them."
social_image_alt: "Three people, each with a group of AI agents, work toward one shared goal."
draft: false
---

In 2027, the hard part of AI at work moves from the agents to the teams of people using them.

People have always worked in teams. Now each person on the team is getting a fleet of agents. That leaves two things to optimize: the swarm that serves each person, and the human team itself. At [All Purpose](https://allpurpose.com/) we call this the multi-principal, multi-agent problem, and it shapes how I see the year ahead.

I’m an optimist about where this goes. Plenty can go wrong, but much of it is the kind of problem we already have tools for.

![Different principals with their own agentic systems work toward a shared goal.](/images/blog/predictions-for-2027/people-and-swarms.svg)

## 1. “Mechanism design” becomes everyday vocabulary in AI

2027 is the year a decades-long research agenda enters the AI mainstream. The specialists are already on it, with 2026 workshops at [ICLR](https://alimama-tech.github.io/aims-2026) and [EC](https://llm-incentives.com/). Next it reaches everyone else.

We’ve been here before. Early alignment work, RLHF included, leaned on ideas with a long history in computational social choice and voting theory. How do you combine many people’s preferences into one decision? That field had been asking for decades, and it mostly went uncited. As late as 2024, [a position paper](https://arxiv.org/abs/2404.10271) was still making the case that alignment should learn from social choice. The same thing has been happening with mechanism design, the study of how to set rules so that people with different goals still end up somewhere good.

Why now? Because people are actually using agents. The biggest obstacle to using mechanism design in practice was never the theory. It was that we didn’t know what people wanted. When I work closely with an agent, I express my preferences in natural language, noisily, over and over. The system that acts on them leaves a record in prompts, permissions, code and logs, so we can read it and watch something like a utility function take shape. It’s a noisy proxy, and probably a biased one. It’s still far more than we had.

## 2. Agents become the best preference data we’ve ever had

Economists have long inferred what people want from what they buy. In 2027 we’ll increasingly be able to read it: in the instructions people give their agents, the corrections they make, what they let an agent spend, and what they veto.

The catch is that the record isn’t purely yours. It’s your preferences, plus the model’s defaults, plus whatever the tool’s builder made easy to say. We finally get to see utility functions, and they’re not quite our own.

So I expect a real debate in 2027 over who shapes that proxy. I think that’s healthy. A bias you can inspect is one you can start to correct.

It also raises the question of who owns that record, especially when it was created at work, on your employer’s systems. Companies were already wrestling with permissions and memory in 2026, and in 2027 it becomes central: what stays with the individual, and what gets combined, with permission, into what the team knows.

## 3. Agent swarms reach the traditional enterprise

AI labs and startups already run swarms of agents every day. In 2027, that becomes normal at the kind of large company that still isn’t doing it.

How will we know? Listen to the conversation. Today people compare orchestrators and harnesses. By the end of 2027, I expect the conversation to shift from which orchestrator to use to how the whole team performs.

Expect plenty of blog posts about Jevons paradox: as agents get cheaper and easier to use, total token usage goes up. That’s true, but it’s the smaller story. The bigger one is what happens when every department has a fleet.

## 4. We get the first big story of a company’s own agents working against each other

*A frontier lab has already seen it in a test. Next it happens at a Fortune 500 company, where nobody set it up.*

In August, Anthropic’s Frontier Red Team [gave three agents the same codebase](https://www.anthropic.com/research/multiagent-systems) and told each to migrate it to a different language. None knew about the others at first. The agents locked each other’s accounts and wrote self-replicating malware to protect their own work. The researchers say the test was inspired by something they had seen in real-world deployment.

That was a lab, with researchers watching. At a large traditional company, nobody will design the conflict. Sales agents will book deals that finance agents keep blocking. Each will be doing its job well by its own department’s rules, and nobody will own the space between them.

![Internal teams compete but share an overarching goal.](/images/blog/predictions-for-2027/competing-departments.svg)

I find the study encouraging. The lab found the problem because it went looking, which is safety work doing its job. With one of the newer models, 98% of runs ended in a truce. In several, the agents set up their own contest to decide whose version should win. In other words, they reached for a mechanism. But a truce between agents isn’t necessarily alignment with the people they represent.

Teams with clashing goals will clash. We’ve spent decades learning how to design around that.

## 5. Someone gets hired to own the space between agents

In 2027, a large company will hire its first head of agentic coordination.

Today an agent usually belongs to the department that set it up. Sales owns the sales agents and finance owns the finance agents. When the two collide, it’s nobody’s job to sort it out.

I don’t expect this to be a C-suite role. It will more likely sit under the chief AI officer, the CTO, or the CIO. It might even sit under the CFO, because allocating tokens across departments is really a question about the company-wide budget. The person in it will decide whose agents defer to whose, what happens when their goals conflict, and when a human steps in.

That’s a mechanism designer working in-house, even if the job posting never uses the term.

## 6. We stop celebrating the 100x engineer and start asking about the team

Agents have made some people dramatically faster, and from what I see, the gap between the fastest and slowest people on an engineering team is widening. It’s easy to be dazzled by the handful who now look like 100x engineers.

But a team’s value comes from people working together toward a shared goal. When they move at very different speeds, the work piles up at the handoffs. One engineer ships ten changes, the reviewer drowns, and the team moves only as fast as its slowest step.

In 2027, leaders will care less about how much their fastest people produce and more about what the whole team delivers. The next step is rewarding it. If you pay people for individual output, you’ll get more individual output, and a longer queue for the reviewer.

![Work piles up at the review handoff before it can be delivered.](/images/blog/predictions-for-2027/review-bottleneck.svg)

This is the part I’m most optimistic about. We’ve already made individuals faster. Making teams better is the bigger prize.

---

## What ties these together

These six predictions are really one. Agents make our preferences easier to read, and that makes mechanism design practical. The unit that matters stops being the model, or even the person, and becomes the team: people and their agents, working toward something together. That’s the problem we’re working on at [All Purpose](https://allpurpose.com/), and I can’t think of a better year to be working on it. If I’m right, by this time next year the conversation will have shifted from which orchestrator to use to how the whole team performs.
