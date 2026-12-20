// The host app of the croquis: a chat. The drawing gives it an image when it
// is done, or null. The host decides: send it, drop it, or draw again.
const $ = id => document.getElementById(id)

export const makeChat = ({ onDraw, onGone }) => {
  let image = null

  const receives = next => {
    image = next
    $('draft').classList.toggle('open', image !== null)
    if (image) $('draftImage').src = image
  }

  const bubble = (content, name) => {
    const node = document.createElement('div')
    node.className = 'bubble mine ' + name
    node.append(content)
    $('messages').append(node)
    $('messages').scrollTop = 1e6
  }

  $('draw').onclick = $('draft').onclick = onDraw
  $('drop').onclick = event => {
    event.stopPropagation()
    receives(null)
    onGone()
  }
  $('send').onclick = () => {
    const text = $('message').value.trim()
    if (image) {
      bubble(Object.assign(document.createElement('img'), { src: image, alt: 'A drawing' }), 'image')
      receives(null)
      onGone()
    }
    if (text) bubble(text, '')
    $('message').value = ''
  }

  return { receives }
}
