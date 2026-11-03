# Backend controller endpoints

| Method | Route | Handler | Effective attribute policy | Parameters |
|---|---|---|---|---|
| GET | `/api/account/moderator-view-account-list` | AccountController.ModeratorViewAccountList | Moderator | role: String, status: Nullable`1, search: String, page: Int32, pageSize: Int32 |
| GET | `/api/account/moderator-view-account-detail/{id:guid}` | AccountController.ModeratorViewAccountDetail | Moderator | id: Guid |
| GET | `/api/address/location-tree` | AddressController.GetLocationTree | AllowAnonymous | cancellationToken: CancellationToken |
| GET | `/api/address/suggest` | AddressController.Suggest | AllowAnonymous | q: String, limit: Int32, cancellationToken: CancellationToken |
| POST | `/api/Auth/register` | AuthController.Register | Public (Auth entry endpoints) | request: RegisterRequest |
| POST | `/api/Auth/login` | AuthController.Login | Public (Auth entry endpoints) | request: LoginRequest |
| POST | `/api/Auth/refresh` | AuthController.RefreshToken | Public (Auth entry endpoints) | request: RefreshTokenRequest |
| POST | `/api/Auth/google` | AuthController.GoogleLogin | Public (Auth entry endpoints) | request: GoogleLoginRequest |
| POST | `/api/Auth/change-password` | AuthController.ChangePassword | Authenticated | request: ChangePasswordRequest |
| POST | `/api/Auth/forgot-password` | AuthController.ForgotPassword | Public (Auth entry endpoints) | request: ForgotPasswordRequest |
| POST | `/api/Auth/reset-password` | AuthController.ResetPassword | Public (Auth entry endpoints) | request: ResetPasswordRequest |
| POST | `/api/Auth/resend-verify` | AuthController.ResendVerifyEmail | Public (Auth entry endpoints) | request: ResendVerifyRequest |
| POST | `/api/Auth/verify-email` | AuthController.VerifyEmail | Public (Auth entry endpoints) | request: VerifyEmailRequest |
| POST | `/api/Auth/set-role` | AuthController.SetRole | Authenticated | request: SetRoleRequest |
| POST | `/api/Auth/logout` | AuthController.Logout | Public (Auth entry endpoints) | request: LogoutRequest |
| GET | `/api/BlogCategory/moderator-view-blog-category-list` | BlogCategoryController.ModeratorViewBlogCategoryList | Moderator | search: String, page: Int32, pageSize: Int32, isDeleted: Nullable`1 |
| GET | `/api/BlogCategory/moderator-view-blog-category-detail/{id:guid}` | BlogCategoryController.ModeratorViewBlogCategoryDetail | Moderator | id: Guid |
| POST | `/api/BlogCategory/moderator-create-blog-category` | BlogCategoryController.ModeratorCreateBlogCategory | Moderator | req: CreateBlogCategoryRequest |
| PUT | `/api/BlogCategory/moderator-update-blog-category/{id:guid}` | BlogCategoryController.ModeratorUpdateBlogCategory | Moderator | id: Guid, req: UpdateBlogCategoryRequest |
| PUT | `/api/BlogCategory/moderator-toggle-status/{id:guid}` | BlogCategoryController.ModeratorToggleCategoryStatus | Moderator | id: Guid, activate: Boolean |
| GET | `/api/Blog` | BlogController.GetPublicBlogList | AllowAnonymous | search: String, page: Int32, pageSize: Int32, categoryId: Nullable`1, sort: String |
| GET | `/api/Blog/moderator-view-blog-list` | BlogController.ModeratorViewBlogList | Moderator | search: String, page: Int32, pageSize: Int32, status: Nullable`1, isDeleted: Nullable`1, categoryId: Nullable`1, sort: String |
| GET | `/api/Blog/moderator-view-blog-detail/{id:guid}` | BlogController.ModeratorViewBlogDetail | Moderator | id: Guid |
| GET | `/api/Blog/by-slug/{slug}` | BlogController.GetBlogBySlug | AllowAnonymous | slug: String |
| GET | `/api/Blog/categories` | BlogController.GetCategories | AllowAnonymous |  |
| POST | `/api/Blog/moderator-create-blog` | BlogController.ModeratorCreateBlog | Moderator | req: CreateBlogRequest |
| PUT | `/api/Blog/moderator-update-blog/{id:guid}` | BlogController.ModeratorUpdateBlog | Moderator | id: Guid, req: UpdateBlogRequest |
| PUT | `/api/Blog/moderator-toggle-blog-status/{id:guid}` | BlogController.ModeratorToggleBlogStatus | Moderator | id: Guid, activate: Boolean |
| GET | `/api/bookings/family/approved-applications` | BookingsController.GetApprovedApplications | Authenticated AND Family |  |
| POST | `/api/bookings` | BookingsController.Create | Authenticated AND Family | request: CreateBookingRequest |
| GET | `/api/bookings/family` | BookingsController.GetFamilyBookings | Authenticated AND Family | query: BookingListQuery |
| GET | `/api/bookings/caregiver` | BookingsController.GetCaregiverBookings | Authenticated AND Caregiver | query: BookingListQuery |
| GET | `/api/bookings/{bookingId:guid}` | BookingsController.GetDetail | Authenticated AND Family,Caregiver | bookingId: Guid |
| PUT | `/api/bookings/{bookingId:guid}` | BookingsController.Update | Authenticated AND Family | bookingId: Guid, request: UpdateBookingRequest |
| POST | `/api/bookings/{bookingId:guid}/respond` | BookingsController.Respond | Authenticated AND Caregiver | bookingId: Guid, request: RespondBookingRequest |
| GET | `/api/bookings/{bookingId:guid}/contract` | BookingsController.GetCareAgreement | Authenticated AND Family,Caregiver | bookingId: Guid |
| GET | `/api/contracts/family` | CareAgreementsController.GetFamilyCareAgreements | Family,Caregiver AND Family | query: FamilyCareAgreementListQuery |
| GET | `/api/contracts/{contractId:guid}` | CareAgreementsController.GetFamilyCareAgreementDetail | Family,Caregiver AND Family | contractId: Guid |
| GET | `/api/contracts/caregiver` | CareAgreementsController.GetCaregiverCareAgreements | Family,Caregiver AND Caregiver | query: CaregiverCareAgreementListQuery |
| GET | `/api/contracts/caregiver/{contractId:guid}` | CareAgreementsController.GetCaregiverCareAgreementDetail | Family,Caregiver AND Caregiver | contractId: Guid |
| POST | `/api/contracts/{contractId:guid}/sign` | CareAgreementsController.Sign | Family,Caregiver | contractId: Guid |
| GET | `/api/contracts/{contractId:guid}/download` | CareAgreementsController.Download | Family,Caregiver | contractId: Guid |
| POST | `/api/care-requests/{careRequestId:guid}/apply` | CareApplicationsController.Apply | Authenticated | careRequestId: Guid |
| GET | `/api/care-applications/me` | CareApplicationsController.GetMyApplications | Authenticated | page: Int32, pageSize: Int32 |
| POST | `/api/care-applications/{applicationId:guid}/withdraw` | CareApplicationsController.Withdraw | Authenticated | applicationId: Guid |
| GET | `/api/care-requests/{careRequestId:guid}/applications` | CareApplicationsController.GetForFamily | Authenticated | careRequestId: Guid, status: Nullable`1 |
| POST | `/api/care-applications/{applicationId:guid}/review` | CareApplicationsController.Review | Authenticated | applicationId: Guid, request: ReviewCareApplicationRequest |
| GET | `/api/caregiver/care-requests` | CaregiverCareRequestDiscoveryController.GetList | Caregiver | query: CaregiverCareRequestDiscoveryQuery |
| GET | `/api/caregiver/care-requests/filter-options` | CaregiverCareRequestDiscoveryController.GetFilterOptions | Caregiver |  |
| GET | `/api/caregiver/care-requests/{careRequestId:guid}` | CaregiverCareRequestDiscoveryController.GetDetail | Caregiver | careRequestId: Guid |
| GET | `/api/caregiver/dashboard` | CaregiverDashboardController.Get | Caregiver |  |
| GET | `/api/caregiver/care-requests/favorites` | CaregiverFavoriteCareRequestsController.GetFavorites | Caregiver | page: Int32, pageSize: Int32 |
| POST | `/api/caregiver/care-requests/{careRequestId:guid}/favorite/toggle` | CaregiverFavoriteCareRequestsController.Toggle | Caregiver | careRequestId: Guid |
| GET | `/api/caregivers` | CaregiversController.GetList | AllowAnonymous | request: CaregiverListRequest |
| GET | `/api/caregivers/{caregiverProfileId:guid}` | CaregiversController.GetDetail | AllowAnonymous | caregiverProfileId: Guid |
| GET | `/api/caregivers/favorites/me` | CaregiversController.GetFavorites | Family | page: Int32, pageSize: Int32 |
| POST | `/api/caregivers/{caregiverProfileId:guid}/favorite/toggle` | CaregiversController.ToggleFavorite | Family | caregiverProfileId: Guid |
| GET | `/api/caregiver-verifications/me` | CaregiverVerificationController.GetMyRequests | Caregiver |  |
| POST | `/api/caregiver-verifications/identity/draft` | CaregiverVerificationController.CreateIdentityDraft | Caregiver |  |
| POST | `/api/caregiver-verifications/certificate/draft` | CaregiverVerificationController.CreateCertificateDraft | Caregiver | request: CreateCertificateVerificationRequest |
| POST | `/api/caregiver-verifications/health-certificate/draft` | CaregiverVerificationController.CreateHealthCertificateDraft | Caregiver |  |
| POST | `/api/caregiver-verifications/{requestId:guid}/documents` | CaregiverVerificationController.UploadDocument | Caregiver | requestId: Guid, request: UploadVerificationDocumentRequest |
| POST | `/api/caregiver-verifications/{requestId:guid}/submit` | CaregiverVerificationController.Submit | Caregiver | requestId: Guid |
| DELETE | `/api/caregiver-verifications/{requestId:guid}/documents/{documentId:guid}` | CaregiverVerificationController.DeleteDocument | Caregiver | requestId: Guid, documentId: Guid |
| GET | `/api/care-requests/moderator-view-care-list` | CareRequestAdminController.GetList | Moderator | status: Nullable`1, moderationStatus: Nullable`1, search: String, page: Int32, pageSize: Int32 |
| GET | `/api/care-requests/moderator-view-care-detail/{id:guid}` | CareRequestAdminController.GetDetail | Moderator | id: Guid |
| PATCH | `/api/care-requests/moderator-review-care-request/{id:guid}` | CareRequestAdminController.Review | Moderator | id: Guid, request: ModerateCareRequestRequest |
| PATCH | `/api/care-requests/moderator-deactivate-care-request/{id:guid}` | CareRequestAdminController.Deactivate | Moderator | id: Guid |
| GET | `/api/care-requests/my` | CareRequestController.GetMy | Family |  |
| GET | `/api/care-requests/prefill` | CareRequestController.GetPrefill | Family |  |
| GET | `/api/care-requests/{id:guid}` | CareRequestController.GetDetail | Family | id: Guid |
| POST | `/api/care-requests` | CareRequestController.Create | Family | request: CreateCareRequestRequest |
| PUT | `/api/care-requests/{id:guid}` | CareRequestController.Update | Family | id: Guid, request: UpdateCareRequestRequest |
| DELETE | `/api/care-requests/{id:guid}` | CareRequestController.Delete | Family | id: Guid |
| POST | `/api/care-requests/{id:guid}/toggle-visibility` | CareRequestController.ToggleVisibility | Family | id: Guid |
| GET | `/api/care-tasks/family/contracts` | CareTaskController.GetFamilyContracts | Authenticated AND Family |  |
| GET | `/api/care-tasks/family/occurrences` | CareTaskController.GetFamilyOccurrences | Authenticated AND Family | contractId: Guid, date: DateOnly |
| GET | `/api/care-tasks/templates/{templateId:guid}` | CareTaskController.GetTemplate | Authenticated AND Family | templateId: Guid |
| POST | `/api/care-tasks/templates` | CareTaskController.CreateTemplate | Authenticated AND Family | request: CreateCareTaskTemplateRequest |
| PUT | `/api/care-tasks/templates/{templateId:guid}` | CareTaskController.UpdateTemplate | Authenticated AND Family | templateId: Guid, request: UpdateCareTaskTemplateRequest |
| DELETE | `/api/care-tasks/templates/{templateId:guid}` | CareTaskController.DeleteTemplate | Authenticated AND Family | templateId: Guid |
| GET | `/api/care-tasks/caregiver` | CareTaskController.GetCaregiverOccurrences | Authenticated AND Caregiver | fromDate: DateOnly, toDate: DateOnly |
| GET | `/api/care-tasks/caregiver/today` | CareTaskController.GetCaregiverToday | Authenticated AND Caregiver |  |
| GET | `/api/care-tasks/occurrences/{occurrenceId:guid}` | CareTaskController.GetOccurrence | Authenticated AND Family,Caregiver | occurrenceId: Guid |
| POST | `/api/care-tasks/occurrences/{occurrenceId:guid}/complete` | CareTaskController.CompleteOccurrence | Authenticated AND Caregiver | occurrenceId: Guid, request: CompleteCareTaskOccurrenceRequest |
| POST | `/api/care-tasks/occurrences/{occurrenceId:guid}/evidences` | CareTaskController.UploadEvidence | Authenticated AND Caregiver | occurrenceId: Guid, request: UploadCareTaskEvidenceRequest, cancellationToken: CancellationToken |
| DELETE | `/api/care-tasks/occurrences/{occurrenceId:guid}/evidences/{evidenceId:guid}` | CareTaskController.DeleteEvidence | Authenticated AND Caregiver | occurrenceId: Guid, evidenceId: Guid, cancellationToken: CancellationToken |
| GET | `/api/communication/conversations` | CommunicationController.GetConversations | Authenticated |  |
| GET | `/api/communication/unread-count` | CommunicationController.GetUnreadCount | Authenticated |  |
| POST | `/api/communication/conversations/{id:guid}/mark-read` | CommunicationController.MarkConversationRead | Authenticated | id: Guid |
| GET | `/api/communication/conversations/{id:guid}/messages` | CommunicationController.GetMessages | Authenticated | id: Guid, page: Int32, pageSize: Int32 |
| POST | `/api/communication/conversations` | CommunicationController.GetOrCreateConversation | Authenticated | dto: GetOrCreateConversationDto |
| POST | `/api/communication/conversations/{id:guid}/messages` | CommunicationController.SendMessage | Authenticated | id: Guid, dto: SendMessageDto |
| DELETE | `/api/communication/messages/{id:guid}` | CommunicationController.DeleteMessage | Authenticated | id: Guid |
| POST | `/api/communication/messages/{id:guid}/report` | CommunicationController.ReportMessage | Authenticated | id: Guid, dto: ReportMessageDto |
| PATCH | `/api/communication/conversations/{id:guid}/status` | CommunicationController.UpdateConversationStatus | Authenticated | id: Guid, dto: UpdateConversationStatusDto |
| POST | `/api/contact-requests` | ContactRequestController.Create | Authenticated AND Family | request: CreateContactRequestRequest |
| GET | `/api/contact-requests/family` | ContactRequestController.GetForFamily | Authenticated AND Family | query: ContactRequestListQuery |
| GET | `/api/contact-requests/caregiver` | ContactRequestController.GetForCaregiver | Authenticated AND Caregiver | query: ContactRequestListQuery |
| GET | `/api/contact-requests/{contactRequestId:guid}` | ContactRequestController.GetDetail | Authenticated AND Family,Caregiver | contactRequestId: Guid |
| POST | `/api/contact-requests/{contactRequestId:guid}/cancel` | ContactRequestController.Cancel | Authenticated AND Family | contactRequestId: Guid |
| POST | `/api/contact-requests/{contactRequestId:guid}/respond` | ContactRequestController.Respond | Authenticated AND Caregiver | contactRequestId: Guid, request: RespondContactRequestRequest |
| GET | `/moderator/dashboard` | DashboardController.ModeratorDashboard | Moderator |  |
| GET | `/manager/dashboard` | DashboardController.ManagerDashboard | Manager |  |
| PUT | `/api/onboarding/family/profile` | FamilyOnboardingController.UpdateFamilyProfile | Authenticated | request: UpdateFamilyProfileRequest |
| POST | `/api/onboarding/family/elder` | FamilyOnboardingController.CreateElder | Authenticated | request: FamilyOnboardingElderRequest |
| GET | `/api/Faq/public` | FaqController.GetPublicFaqs | AllowAnonymous | search: String, category: String, page: Int32, pageSize: Int32 |
| GET | `/api/Faq` | FaqController.ModeratorViewFaqList | Moderator | search: String, isActive: Nullable`1, category: String, page: Int32, pageSize: Int32 |
| GET | `/api/Faq/categories` | FaqController.ModeratorViewFaqCategories | Moderator |  |
| GET | `/api/Faq/{id:guid}` | FaqController.ModeratorViewFaqDetail | Moderator | id: Guid |
| POST | `/api/Faq` | FaqController.ModeratorCreateFaq | Moderator | request: CreateFaqRequest |
| PUT | `/api/Faq/{id:guid}` | FaqController.ModeratorUpdateFaq | Moderator | id: Guid, request: UpdateFaqRequest |
| PATCH | `/api/Faq/{id:guid}/toggle-status` | FaqController.ModeratorToggleFaqStatus | Moderator | id: Guid |
| GET | `/api/finance/reports/summary` | FinanceReportController.GetSummary | Manager,FinanceStaff | query: FinanceReportQuery |
| GET | `/api/finance/reports/transactions/export` | FinanceReportController.ExportTransactions | Manager,FinanceStaff | query: FinanceReportQuery |
| GET | `/api/manager/accounts` | ManagerAccountsController.List | Manager,Admin | query: ManagerAccountListQuery |
| GET | `/api/manager/accounts/{userId:guid}` | ManagerAccountsController.Detail | Manager,Admin | userId: Guid |
| POST | `/api/manager/accounts` | ManagerAccountsController.Create | Manager,Admin | request: ManagerCreateAccountRequest |
| PUT | `/api/manager/accounts/{userId:guid}` | ManagerAccountsController.Update | Manager,Admin | userId: Guid, request: ManagerUpdateAccountRequest |
| PATCH | `/api/manager/accounts/{userId:guid}/role` | ManagerAccountsController.ChangeRole | Manager,Admin | userId: Guid, request: ManagerChangeRoleRequest |
| PATCH | `/api/manager/accounts/{userId:guid}/status` | ManagerAccountsController.ChangeStatus | Manager,Admin | userId: Guid, request: ManagerUpdateAccountStatusRequest |
| DELETE | `/api/manager/accounts/{userId:guid}` | ManagerAccountsController.Deactivate | Manager,Admin | userId: Guid |
| PATCH | `/api/manager/accounts/{userId:guid}/restore` | ManagerAccountsController.Restore | Manager,Admin | userId: Guid |
| GET | `/api/manager/audit-logs` | ManagerAuditLogController.GetList | Manager,Admin | query: AdminAuditLogQuery |
| GET | `/api/manager/audit-logs/filter-options` | ManagerAuditLogController.GetFilterOptions | Manager,Admin |  |
| GET | `/api/manager/audit-logs/{id:guid}` | ManagerAuditLogController.GetDetail | Manager,Admin | id: Guid |
| GET | `/api/manager/business-reports/{reportType}/export` | ManagerBusinessReportController.Export | Manager | reportType: String, query: ManagerBusinessReportQuery |
| GET | `/api/manager/business-reports/summary` | ManagerBusinessReportController.GetSummary | Manager | query: ManagerBusinessSummaryQuery |
| GET | `/api/manager/master-data/skills` | ManagerMasterDataController.GetSkills | Manager,Admin | query: MasterDataListQuery |
| GET | `/api/manager/master-data/skills/{skillId:guid}` | ManagerMasterDataController.GetSkillById | Manager,Admin | skillId: Guid |
| POST | `/api/manager/master-data/skills` | ManagerMasterDataController.CreateSkill | Manager,Admin | request: CreateSkillMasterDataRequest |
| PUT | `/api/manager/master-data/skills/{skillId:guid}` | ManagerMasterDataController.UpdateSkill | Manager,Admin | skillId: Guid, request: UpdateSkillMasterDataRequest |
| PATCH | `/api/manager/master-data/skills/{skillId:guid}/status` | ManagerMasterDataController.UpdateSkillStatus | Manager,Admin | skillId: Guid, request: UpdateMasterDataStatusRequest |
| GET | `/api/manager/master-data/contract-templates` | ManagerMasterDataController.GetContractTemplates | Manager,Admin | query: MasterDataListQuery |
| GET | `/api/manager/master-data/contract-templates/{templateId:guid}` | ManagerMasterDataController.GetContractTemplateById | Manager,Admin | templateId: Guid |
| POST | `/api/manager/master-data/contract-templates` | ManagerMasterDataController.CreateContractTemplate | Manager,Admin | request: CreateContractTemplateMasterDataRequest |
| PUT | `/api/manager/master-data/contract-templates/{templateId:guid}` | ManagerMasterDataController.UpdateContractTemplate | Manager,Admin | templateId: Guid, request: UpdateContractTemplateMasterDataRequest |
| PATCH | `/api/manager/master-data/contract-templates/{templateId:guid}/status` | ManagerMasterDataController.UpdateContractTemplateStatus | Manager,Admin | templateId: Guid, request: UpdateMasterDataStatusRequest |
| GET | `/api/manager/subscription-plans` | ManagerSubscriptionPlanController.GetPlans | Manager,FinanceStaff | query: ManagerSubscriptionPlanListQuery |
| GET | `/api/manager/subscription-plans/{id:guid}` | ManagerSubscriptionPlanController.GetPlanDetail | Manager,FinanceStaff | id: Guid |
| POST | `/api/manager/subscription-plans` | ManagerSubscriptionPlanController.CreatePlan | Manager,FinanceStaff | request: ManagerSubscriptionPlanUpsertRequest |
| PUT | `/api/manager/subscription-plans/{id:guid}` | ManagerSubscriptionPlanController.UpdatePlan | Manager,FinanceStaff | id: Guid, request: ManagerSubscriptionPlanUpsertRequest |
| PATCH | `/api/manager/subscription-plans/{id:guid}/status` | ManagerSubscriptionPlanController.UpdatePlanStatus | Manager,FinanceStaff | id: Guid, request: ManagerSubscriptionPlanStatusRequest |
| PATCH | `/api/manager/subscription-plans/display-order` | ManagerSubscriptionPlanController.UpdateDisplayOrder | Manager,FinanceStaff | request: ManagerSubscriptionPlanDisplayOrderRequest |
| GET | `/api/manager/system-announcements` | ManagerSystemAnnouncementController.GetList | Manager,Admin | query: SystemAnnouncementListQuery |
| GET | `/api/manager/system-announcements/target-roles` | ManagerSystemAnnouncementController.GetTargetRoles | Manager,Admin |  |
| GET | `/api/manager/system-announcements/{id:guid}` | ManagerSystemAnnouncementController.GetDetail | Manager,Admin | id: Guid |
| POST | `/api/manager/system-announcements` | ManagerSystemAnnouncementController.Create | Manager,Admin | request: CreateSystemAnnouncementRequest |
| PUT | `/api/manager/system-announcements/{id:guid}` | ManagerSystemAnnouncementController.Update | Manager,Admin | id: Guid, request: UpdateSystemAnnouncementRequest |
| PATCH | `/api/manager/system-announcements/{id:guid}/status` | ManagerSystemAnnouncementController.UpdateStatus | Manager,Admin | id: Guid, request: UpdateSystemAnnouncementStatusRequest |
| GET | `/api/moderation/history` | ModerationHistoryController.GetList | Moderator | query: ModerationHistoryQuery |
| GET | `/api/moderation/history/{id:guid}` | ModerationHistoryController.GetDetail | Moderator | id: Guid |
| PATCH | `/api/moderator/accounts/{userId:guid}/status` | ModeratorAccountStatusController.ChangeStatus | Moderator | userId: Guid, request: ModeratorAccountStatusRequest |
| GET | `/api/moderation/verifications` | ModeratorVerificationController.GetList | Moderator | status: Nullable`1, requestType: Nullable`1, search: String, page: Int32, pageSize: Int32 |
| GET | `/api/moderation/verifications/{requestId:guid}` | ModeratorVerificationController.GetDetail | Moderator | requestId: Guid |
| POST | `/api/moderation/verifications/{requestId:guid}/approve` | ModeratorVerificationController.Approve | Moderator | requestId: Guid |
| POST | `/api/moderation/verifications/{requestId:guid}/reject` | ModeratorVerificationController.Reject | Moderator | requestId: Guid, request: RejectVerificationRequest |
| GET | `/api/notifications/me` | NotificationController.GetMyNotifications | Authenticated | page: Int32, pageSize: Int32 |
| GET | `/api/notifications/unread-count` | NotificationController.GetUnreadCount | Authenticated |  |
| POST | `/api/notifications/{id:guid}/mark-read` | NotificationController.MarkRead | Authenticated | id: Guid |
| POST | `/api/notifications/mark-all-read` | NotificationController.MarkAllRead | Authenticated |  |
| POST | `/api/moderation/notifications` | NotificationController.ModeratorSendDirectNotification | Authenticated AND Moderator | request: SendModeratorNotificationRequest |
| GET | `/api/moderation/notifications` | NotificationController.ModeratorViewSentNotifications | Authenticated AND Moderator | page: Int32, pageSize: Int32 |
| GET | `/api/moderation/notifications/{id:guid}` | NotificationController.ModeratorViewSentNotificationDetail | Authenticated AND Moderator | id: Guid |
| GET | `/api/Onboarding/status` | OnboardingController.GetStatus | Authenticated |  |
| GET | `/api/Onboarding/skills` | OnboardingController.GetSkills | Authenticated |  |
| GET | `/api/Onboarding/caregiver/options` | OnboardingController.GetCaregiverOptions | Authenticated AND Caregiver |  |
| PUT | `/api/Onboarding/caregiver/profile` | OnboardingController.UpdateCaregiverProfile | Authenticated | request: UpdateCaregiverProfileRequest |
| PUT | `/api/Onboarding/caregiver/skills` | OnboardingController.UpdateCaregiverSkills | Authenticated | request: UpdateCaregiverSkillsRequest |
| PUT | `/api/Onboarding/caregiver/availability` | OnboardingController.UpdateCaregiverAvailability | Authenticated | request: UpdateCaregiverAvailabilityRequest |
| GET | `/api/Profile` | ProfileController.GetPersonalProfile | Authenticated |  |
| GET | `/api/Profile/completeness` | ProfileController.GetCompleteness | Authenticated |  |
| GET | `/api/Profile/public/{userId:guid}` | ProfileController.GetPublicProfile | AllowAnonymous | userId: Guid |
| PUT | `/api/Profile` | ProfileController.UpdatePersonalInfo | Authenticated | request: UpdatePersonalInfoRequest |
| POST | `/api/Profile/upload-avatar` | ProfileController.UploadAvatar | Authenticated | file: IFormFile |
| POST | `/api/Profile/certificates` | ProfileController.AddCertificate | Authenticated | request: CreateCaregiverCertificateRequest |
| GET | `/api/Profile/elderly` | ProfileController.GetElderProfiles | Authenticated |  |
| POST | `/api/Profile/elderly` | ProfileController.CreateElderProfile | Authenticated | request: CreateElderProfileRequest |
| PUT | `/api/Profile/elderly/{elderId}` | ProfileController.UpdateElderProfile | Authenticated | elderId: Guid, request: UpdateElderProfileRequest |
| DELETE | `/api/Profile/elderly/{elderId}` | ProfileController.DeleteElderProfile | Authenticated | elderId: Guid |
| GET | `/api/recommendations/caregivers-for-care-request/{careRequestId:guid}` | RecommendationController.GetCaregiverRecommendations | Authenticated AND Family | careRequestId: Guid, query: RecommendationQuery |
| GET | `/api/recommendations/care-requests-for-me` | RecommendationController.GetCareRequestRecommendations | Authenticated AND Caregiver | query: RecommendationQuery |
| POST | `/api/reports/care-requests/{id:guid}` | ReportController.ReportCareRequest | Authenticated | id: Guid, request: CreateReportRequest |
| POST | `/api/reports/care-requests/{id:guid}/with-media` | ReportController.ReportCareRequestWithMedia | Authenticated | id: Guid, request: CreateReportWithMediaRequest, cancellationToken: CancellationToken |
| POST | `/api/reports/profiles/{id:guid}` | ReportController.ReportProfile | Authenticated | id: Guid, request: CreateReportRequest |
| POST | `/api/reports/profiles/{id:guid}/with-media` | ReportController.ReportProfileWithMedia | Authenticated | id: Guid, request: CreateReportWithMediaRequest, cancellationToken: CancellationToken |
| GET | `/api/reports/moderator-view-report-list` | ReportController.ModeratorViewReportList | Authenticated AND Moderator | status: Nullable`1, entityType: String, search: String, page: Int32, pageSize: Int32 |
| GET | `/api/reports/moderator-view-report-detail/{id:guid}` | ReportController.ModeratorViewReportDetail | Authenticated AND Moderator | id: Guid |
| PATCH | `/api/reports/moderator-resolve-report/{id:guid}` | ReportController.ModeratorResolveReport | Authenticated AND Moderator | id: Guid, request: ResolveReportRequest |
| PATCH | `/api/reports/moderator-toggle-report-status/{id:guid}` | ReportController.ModeratorToggleReportStatus | Authenticated AND Moderator | id: Guid, request: ToggleReportStatusRequest |
| GET | `/api/reviews/family/eligible-bookings` | ReviewsController.GetEligibleBookings | Family | query: ReviewListQuery |
| GET | `/api/reviews/family/me` | ReviewsController.GetMyReviews | Family | query: ReviewListQuery |
| GET | `/api/reviews/caregiver/me` | ReviewsController.GetMyFeedback | Caregiver | query: CaregiverMyFeedbackQuery |
| GET | `/api/reviews/{reviewId:guid}` | ReviewsController.GetDetail | Family | reviewId: Guid |
| POST | `/api/reviews` | ReviewsController.Create | Family | request: CreateCaregiverReviewRequest |
| PUT | `/api/reviews/{reviewId:guid}` | ReviewsController.Update | Family | reviewId: Guid, request: UpdateCaregiverReviewRequest |
| DELETE | `/api/reviews/{reviewId:guid}` | ReviewsController.Delete | Family | reviewId: Guid |
| GET | `/api/reviews/caregivers/{caregiverProfileId:guid}` | ReviewsController.GetCaregiverReviews | AllowAnonymous | caregiverProfileId: Guid, query: ReviewListQuery |
| GET | `/api/subscriptions/context` | SubscriptionController.GetContext | Authenticated AND Family,Caregiver |  |
| GET | `/api/subscriptions/transaction-page` | SubscriptionController.GetTransactionPage | Authenticated AND Family,Caregiver | page: Int32, pageSize: Int32 |
| GET | `/api/subscriptions/plans` | SubscriptionController.GetPlans | AllowAnonymous |  |
| GET | `/api/subscriptions/plans/{code}` | SubscriptionController.GetPlanByCode | AllowAnonymous | code: String |
| GET | `/api/subscriptions/me` | SubscriptionController.GetCurrentSubscription | Authenticated AND Family,Caregiver |  |
| GET | `/api/subscriptions/history` | SubscriptionController.GetHistory | Authenticated AND Family,Caregiver |  |
| GET | `/api/subscriptions/transactions` | SubscriptionController.GetTransactionHistory | Authenticated AND Family,Caregiver |  |
| POST | `/api/subscriptions/subscribe` | SubscriptionController.Subscribe | Authenticated AND Family,Caregiver | request: SubscribeRequest |
| POST | `/api/subscriptions/create-payment` | SubscriptionController.CreatePayment | Authenticated AND Family,Caregiver | request: CreateSubscriptionPaymentRequest |
| GET | `/api/subscriptions/payment-status/{transactionId:guid}` | SubscriptionController.GetPaymentStatus | Authenticated AND Family,Caregiver | transactionId: Guid |
| POST | `/api/subscriptions/mark-transferred/{transactionId:guid}` | SubscriptionController.MarkTransferred | Authenticated AND Family,Caregiver | transactionId: Guid |
| POST | `/api/subscriptions/payos/webhook` | SubscriptionController.PayOsWebhook | AllowAnonymous | request: PayOsWebhookRequest |
| POST | `/api/subscriptions/casso/webhook` | SubscriptionController.CassoWebhook | AllowAnonymous | request: CassoWebhookRequest |
| POST | `/api/subscriptions/cancel-current` | SubscriptionController.CancelCurrent | Authenticated AND Family,Caregiver |  |
| GET | `/api/Admin/admin-view-subscription-plan-list` | SubscriptionController.AdminViewSubscriptionPlanList | Authenticated AND Manager,FinanceStaff | search: String, targetRole: String, isActive: Nullable`1, page: Int32, pageSize: Int32 |
| GET | `/api/Admin/admin-view-subscription-plan-detail/{id:guid}` | SubscriptionController.AdminViewSubscriptionPlanDetail | Authenticated AND Manager,FinanceStaff | id: Guid |
| POST | `/api/Admin/admin-create-subscription-plan` | SubscriptionController.AdminCreateSubscriptionPlan | Authenticated AND Manager,FinanceStaff | request: AdminSubscriptionPlanUpsertRequest |
| PATCH | `/api/Admin/admin-update-subscription-plan/{id:guid}` | SubscriptionController.AdminUpdateSubscriptionPlan | Authenticated AND Manager,FinanceStaff | id: Guid, request: AdminSubscriptionPlanUpsertRequest |
| PATCH | `/api/Admin/admin-update-subscription-plan-status/{id:guid}` | SubscriptionController.AdminUpdateSubscriptionPlanStatus | Authenticated AND Manager,FinanceStaff | id: Guid, request: AdminSubscriptionPlanStatusRequest, isActive: Nullable`1 |