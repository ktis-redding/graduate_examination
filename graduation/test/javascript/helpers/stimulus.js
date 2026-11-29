// Stimulus コントローラをテスト用の DOM にマウントするヘルパー
//
//   import HelloController from "../../app/javascript/controllers/hello_controller.js"
//   await mountController("hello", HelloController, `<div data-controller="hello"></div>`)
//   expect(screen.getByText("Hello World!")).toBeInTheDocument()
import { Application } from "@hotwired/stimulus"
import { screen } from "@testing-library/dom"
import userEvent from "@testing-library/user-event"

let application = null

export async function mountController(identifier, controllerClass, html) {
  document.body.innerHTML = html
  application = Application.start()
  application.register(identifier, controllerClass)
  await nextTick() // Stimulus は MutationObserver で非同期に connect するので1回待つ
  return { application, screen, user: userEvent.setup() }
}

export function stopStimulus() {
  application?.stop()
  application = null
}

export function nextTick() {
  return new Promise((resolve) => setTimeout(resolve, 0))
}
