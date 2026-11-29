import { describe, expect, it } from "vitest"
import HelloController from "../../../app/javascript/controllers/hello_controller.js"
import { mountController } from "../helpers/stimulus.js"

describe("hello_controller", () => {
  it("接続時に Hello World! を表示する", async () => {
    const { screen } = await mountController("hello", HelloController, `<div data-controller="hello"></div>`)

    expect(screen.getByText("Hello World!")).toBeInTheDocument()
  })
})
