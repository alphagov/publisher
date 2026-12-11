'use strict'

window.GOVUK = window.GOVUK || {}
window.GOVUK.analyticsGa4 = window.GOVUK.analyticsGa4 || {}
window.GOVUK.analyticsGa4.analyticsModules = window.GOVUK.analyticsGa4.analyticsModules || {}

;(function (Modules) {
  function Ga4FormSetup () {}

  Ga4FormSetup.prototype.init = function () {
    let forms
    const modules = document.querySelectorAll(
      "[data-module~='ga4-form-setup']"
    )

    Array.from(modules).forEach(function (module) {
      forms = module.querySelectorAll('form')
    })

    Array.from(forms).forEach(function (form) {
      this.addDataAttributes(form)
      this.callFormChangeTracker(form)
      this.redactSelectOnSubmit(form)

      if (form.querySelector('select[multiple="multiple"]')) {
        this.setUpMultipleSelect(form)
      }
    }.bind(this))
  }

  Ga4FormSetup.prototype.addDataAttributes = function (form) {
    const section = form.closest('[data-ga4-section]').getAttribute('data-ga4-section')
    const toolName = form.closest('[data-ga4-tool-name]').getAttribute('data-ga4-tool-name')
    let type

    if (form.querySelector('.gem-c-reorderable-list')) {
      type = 'reorder'
    } else {
      type = 'edit'
    }

    const eventData = {
      event_name: 'form_response',
      type,
      section,
      action: 'Save',
      tool_name: toolName
    }

    const linkData = {
      event_name: 'navigation',
      type: 'generic_link'
    }

    form.setAttribute('data-ga4-form-include-text', '')
    form.setAttribute('data-ga4-form-change-tracking', '')
    form.setAttribute('data-ga4-form-record-json', '')
    form.setAttribute('data-ga4-form-use-text-count', '')
    form.setAttribute('data-ga4-form-use-select-count', '')
    form.setAttribute('data-ga4-limit-to-element-class', 'govuk-link')
    form.setAttribute('data-ga4-form', JSON.stringify(eventData))
    form.setAttribute('data-ga4-link', JSON.stringify(linkData))

    // If the form contains date-input components add ga4-form-section data-attributes
    const dateInputs = form.querySelectorAll('.govuk-date-input')

    Array.from(dateInputs).forEach(function (dateInput) {
      const fieldset = dateInput.closest('fieldset') || dateInput.getElementsByTagName('fieldset')[0]

      if (fieldset) {
        fieldset.setAttribute('data-ga4-form-section', fieldset.querySelector('legend').textContent)
      }
    })

    // If the form contains datetime-fields components add required attributes
    // This is temporary because this is a new component and is not yet fully integrated into the tracking modules
    // This will require some further discussion to determine the desired tracking values for the component
    // So that it can be tracked by the GA4 Form Tracker module we need to add a `govuk-date-input` class to the time inputs
    const dateTimeFields = form.querySelectorAll('.gem-c-datetime-fields')

    Array.from(dateTimeFields).forEach(function (dateTimeField) {
      dateTimeField.querySelector('.gem-c-datetime-fields__date-time-wrapper').classList.add('govuk-date-input')
    })

    // If the form contains sections for redaction add required data-attributes
    const redactableSections = form.querySelectorAll('.js-ga4-redact')

    Array.from(redactableSections).forEach(function (container) {
      const fieldsets = container.querySelectorAll('fieldset')

      Array.from(fieldsets).forEach(function (fieldset) {
        const redactableElements = fieldset.querySelectorAll('input[type="radio"], input[type="checkbox"], select option')

        if (redactableElements.length > 0) {
          Array.from(redactableElements).forEach(function (redactableElement) {
            if (redactableElement.value === 'none' || redactableElement.value === '') {
              redactableElement.setAttribute('data-ga4-redact-permit', true)
            }
          })

          fieldset.setAttribute('data-ga4-redact', true)
        }
      })
    })
  }

  Ga4FormSetup.prototype.redactSelectOnSubmit = function (form) {
    form.parentElement.addEventListener('submit', function (event) {
      if (event.target !== form) return

      const redactedSelects = form.querySelectorAll('fieldset[data-ga4-redact] select')

      Array.from(redactedSelects).forEach(function (select) {
        const selected = select.querySelector('option:checked')
        if (selected && selected.dataset.ga4RedactPermit !== 'true') {
          selected.text = '[REDACTED]'
        }
      })
    }, true)
  }

  Ga4FormSetup.prototype.callFormChangeTracker = function (form) {
    const ga4FormChangeTracker = new window.GOVUK.Modules.Ga4FormChangeTracker(form)

    ga4FormChangeTracker.init()
  }

  // If there are "multiple" select elements we need to
  // set the "ga4-form-use-select-count" data-attribute
  // when multiple selections are made
  Ga4FormSetup.prototype.setUpMultipleSelect = function (form) {
    const select = form.querySelector('select')
    let optionsSelected = []

    select.addEventListener('change', function (e) {
      Array.from(e.target.options).forEach(function (option) {
        if (option.selected && !optionsSelected.includes(option)) {
          optionsSelected.push(option)
        } else if (!option.selected && optionsSelected.includes(option)) {
          optionsSelected = optionsSelected.filter(function (optionSelected) {
            return optionSelected !== option
          })
        }
      })

      if (optionsSelected.length > 1) {
        form.setAttribute('data-ga4-form-use-select-count', '')
      } else {
        form.removeAttribute('data-ga4-form-use-select-count')
      }
    })
  }

  Modules.Ga4FormSetup = Ga4FormSetup
})(window.GOVUK.Modules)
