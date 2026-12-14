// Copyright (c) 2020, Salesforce.org. All rights reserved.
// Use of this source code is governed by a BSD 3-Clause.
// License can be found found in the LICENSE file in this repository.
// Created by Thaddaeus Dahlberg on  5/1/2018.

public with sharing class SummitEventsCancelReviewController {
    public Summit_Events_Registration__c eventRegistration { get; set; }
    public Summit_Events__c eventPage { get; set; }
    public String safeEventHomeLink { get { return SummitEventsShared.getSafeUrl(eventPage != null ? eventPage.Event_Home_Link_URL__c : null); } }
    public SummitEventsInfo eventInformation { get; set; }
    public List<Summit_Events_Appointments__c> appointments { get; set; }
    public String templateSelected { get; set; }
    public Boolean eventIsClosed { get; set; }
    public Boolean eventNotFound { get; set; }
    public String formattedNavDate { get; set; }
    public String eventParameter { get; set; }
    public Summit_Events_Instance__c eventInstance { get; set; }

    public SummitEventsCancelReviewController() {
        eventParameter = ApexPages.currentPage().getParameters().get('eventInfo');
        eventNotFound = true;
        eventIsClosed = false;
        eventRegistration = new Summit_Events_Registration__c();
        templateSelected = SummitEventsShared.getTemplate('');

        if (!String.isBlank(eventParameter)) {
            String decryptedParameter = SummitEventsShared.decryptString(eventParameter, false);
            if (String.isNotBlank(decryptedParameter)) {
                try {
                    eventInformation = (SummitEventsInfo) JSON.deserialize(decryptedParameter, SummitEventsInfo.class);
                } catch (Exception e) {
                    System.debug(e.getMessage());
                }

                if (String.isNotBlank(eventInformation.registrationId)) {
                    eventRegistration = SummitEventsReadShared.getRegistrationById(eventInformation.registrationId);
                    if (eventRegistration != null) {

                        appointments = SummitEventsReadShared.getAppointmentsByRegistrationId(eventRegistration.Id);

                        eventInstance = SummitEventsReadShared.getInstanceById(eventRegistration.Event_Instance__c);
                        eventPage = SummitEventsReadShared.getEventById(eventInstance.Event__c);
                        templateSelected = SummitEventsShared.getTemplate(eventPage.Template__c);
                        eventIsClosed = SummitEventsShared.checkCloseDateTime(eventInstance);

                        if (eventInstance != null) {
                            formattedNavDate = SummitEventsShared.navBreadcrumbBuilder(eventInstance);
                        }

                        eventNotFound = false;
                    }
                }
            }
        }
    }

    public PageReference cancelRegistration() {
        doCRUD regCrud = new doCRUD();
        if (eventRegistration != null) {
            eventRegistration.Status__c = 'Cancelled';
            eventRegistration.Substatus__c = null;
            eventRegistration = regCrud.updateRegistration(eventRegistration);
        }
        PageReference pg = Page.SummitEventsCancelReview;
        pg.getParameters().put('eventInfo', eventParameter);
        pg.setRedirect(true);
        return pg;
    }

    /**
     * Summit Events is a multi-step, guest user, registration solution so CRUD work needs to be done on records where guest record ownership is lost between steps.
     * The security aspects of guest record updating is achieved by:
     * - Using an encrypted cookie on the client browser to keep track of registration id, event id, instance id, and audience
     * - Dividing each controller class into a "with sharing" logic area and a sub "without sharing" CRUD area for purposeful CRUD
     * - When the encrypted cookie is not available as in the cancel registration link an encrypted string is provided through the URL to not expose the SF ID related to the record
     **/

    private without sharing class doCRUD {

        public Summit_Events_Registration__c updateRegistration(Summit_Events_Registration__c newEvtReg) {
            try {
                Database.update(newEvtReg, true, System.AccessLevel.SYSTEM_MODE);
            } catch (Exception ex) {
                System.debug(ex.getMessage());
            }
            return newEvtReg;
        }

    }

}