class NewDesignSystemConstraint
  def matches?(request)
    migrated_content_types(request) || design_system_edit_phase_5(request)
  end

  def migrated_content_types(request)
    allowed_content_types = [
      AnswerEdition,
      HelpPageEdition,
      PlaceEdition,
      TransactionEdition,
      CompletedTransactionEdition,
      LocalTransactionEdition,
      GuideEdition,
    ]

    AllowedContentTypesConstraint.new(allowed_content_types).matches?(request)
  end

  def design_system_edit_phase_5(request)
    phase_5_content_types = [
      SimpleSmartAnswerEdition,
    ]

    AllowedContentTypesConstraint.new(phase_5_content_types).matches?(request) && FeatureConstraint.new("design_system_edit_phase_5").matches?(request)
  end
end
