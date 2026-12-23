# Review / Ship（审查 / PR / 合并前）

适用：审查 diff/PR、准备提交、合并前检查。默认只读；提交/推送/合并需用户明确指令。

## 合同
- Goal：确认改动正确、必要、可验证。
- Done：finding 有证据；门禁通过；风险/未覆盖写明。
- Evidence：`file:line`、复现命令/输出、测试/真实流程证据。
- Boundary：L2 动作（commit/push/PR/merge）只做用户明确要求的。

## 步骤
1. 明确范围：diff、commit、PR；读意图与项目规则。
2. 审查：正确性、边界、安全、测试、兼容性、文档、无关改动。
3. 每条 finding：严重度、`file:line`、复现/证据、影响；区分必修/建议/问题。
4. 高风险改动：用一个未参与实现的 reviewer 独立复核；只保留可复现的 finding。
5. 验证：运行项目门禁与真实行为检查；CI 绿不等于行为正确。
6. 交付：按用户要求 commit/PR；标题 `type(scope): subject`；正文写 Why、What changed、Verification、Risk。
7. 输出：结论、finding、验证证据、未覆盖、下一步。

## 禁止
- 把风格偏好当 bug；没有证据的 finding 不报。
- 未获明确指令时 commit/push/merge。
